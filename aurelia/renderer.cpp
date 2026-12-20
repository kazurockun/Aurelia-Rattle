#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <d3d11.h>
#include <d3dcompiler.h>
#include <wrl/client.h>
#include <cstdio>
#include <filesystem>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using Microsoft::WRL::ComPtr;
namespace fs = std::filesystem;

static void check(HRESULT hr, const char* operation) {
    if (FAILED(hr)) {
        fprintf(stderr, "%s: HRESULT 0x%08lX\n", operation, hr);
        throw std::runtime_error("GPU operation failed");
    }
}

static void require(BOOL ok, const char* operation) {
    if (!ok) throw std::system_error(static_cast<int>(GetLastError()), std::system_category(), operation);
}

constexpr char smokeShader[] = R"(
cbuffer Frame : register(b0) { uint width, height, frame; float time; }
RWTexture2D<float4> outputImage : register(u0);
[numthreads(8,8,1)]
void CSMain(uint3 p : SV_DispatchThreadID) {
    if (p.x >= width || p.y >= height) return;
    float2 uv = (p.xy + 0.5) / float2(width, height);
    outputImage[p.xy] = float4(uv, 0.5 + 0.5 * sin(6.283185 * (uv.x + time)), 1);
}
)";

struct Scene {
    UINT width, height, frames;
    ComPtr<ID3D11Device> device;
    ComPtr<ID3D11DeviceContext> context;
    ComPtr<ID3D11ComputeShader> shader;
    ComPtr<ID3D11Texture2D> target, staging;
    ComPtr<ID3D11UnorderedAccessView> view;
    ComPtr<ID3D11Buffer> constants;
    struct Frame { UINT w, h, index; float time; };

    Scene(UINT w, UINT h, UINT count, bool smoke) : width(w), height(h), frames(count) {
        D3D_FEATURE_LEVEL level = D3D_FEATURE_LEVEL_11_0;
        check(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, &level, 1,
              D3D11_SDK_VERSION, &device, nullptr, &context), "D3D11CreateDevice");
        ComPtr<ID3DBlob> code, diagnostic;
        constexpr UINT flags = D3DCOMPILE_OPTIMIZATION_LEVEL3 | D3DCOMPILE_ENABLE_STRICTNESS;
        HRESULT hr = smoke
            ? D3DCompile(smokeShader, sizeof(smokeShader)-1, "smoke", nullptr, nullptr,
                         "CSMain", "cs_5_0", flags, 0, &code, &diagnostic)
            : D3DCompileFromFile(L"Sunset.hlsl", nullptr, nullptr, "CSMain", "cs_5_0",
                                 flags, 0, &code, &diagnostic);
        if (diagnostic) fwrite(diagnostic->GetBufferPointer(), 1, diagnostic->GetBufferSize(), stderr);
        check(hr, "Compile CSMain");
        check(device->CreateComputeShader(code->GetBufferPointer(), code->GetBufferSize(),
              nullptr, &shader), "CreateComputeShader");
        D3D11_TEXTURE2D_DESC desc{ w,h,1,1,DXGI_FORMAT_R8G8B8A8_UNORM,{1,0},
                                   D3D11_USAGE_DEFAULT,D3D11_BIND_UNORDERED_ACCESS,0,0 };
        check(device->CreateTexture2D(&desc, nullptr, &target), "Create render texture");
        check(device->CreateUnorderedAccessView(target.Get(), nullptr, &view), "Create UAV");
        desc.BindFlags = 0;
        desc.Usage = D3D11_USAGE_STAGING;
        desc.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
        check(device->CreateTexture2D(&desc, nullptr, &staging), "Create staging texture");
        D3D11_BUFFER_DESC buffer{sizeof(Frame), D3D11_USAGE_DEFAULT, D3D11_BIND_CONSTANT_BUFFER, 0,0,0};
        check(device->CreateBuffer(&buffer, nullptr, &constants), "Create frame buffer");
        context->CSSetShader(shader.Get(), nullptr, 0);
        context->CSSetConstantBuffers(0, 1, constants.GetAddressOf());
        context->CSSetUnorderedAccessViews(0, 1, view.GetAddressOf(), nullptr);
    }

    void draw(UINT index, BYTE* rgba) {
        Frame frame{width, height, index, static_cast<float>(index) / 30.0f};
        context->UpdateSubresource(constants.Get(), 0, nullptr, &frame, 0, 0);
        context->Dispatch((width+7)/8, (height+7)/8, 1);
        context->CopyResource(staging.Get(), target.Get());
        D3D11_MAPPED_SUBRESOURCE map{};
        check(context->Map(staging.Get(), 0, D3D11_MAP_READ, 0, &map), "Read frame");
        for (UINT row = 0; row < height; ++row)
            memcpy(rgba + row * width * 4, static_cast<BYTE*>(map.pData) + row * map.RowPitch, width * 4);
        context->Unmap(staging.Get(), 0);
    }
};

struct Handle {
    HANDLE value = nullptr;
    void close() { if (value) CloseHandle(value); value = nullptr; }
    ~Handle() { close(); }
};

// No command shell. Only the child's standard input receives raw pixels.
struct Encoder {
    Handle input, process;
    Encoder(const Scene& scene, bool nvenc, const fs::path& partial) {
        const std::wstring exe = LR"(C:\ffmpeg\bin\ffmpeg.exe)";
        std::wstring args = L"\"" + exe + L"\" -hide_banner -loglevel warning -n -xerror"
            L" -f rawvideo -pix_fmt rgba -video_size " + std::to_wstring(scene.width) + L"x" +
            std::to_wstring(scene.height) + L" -framerate 30 -i pipe:0 -an -pix_fmt yuv420p"
            L" -vf scale=out_color_matrix=bt709 -colorspace bt709 -color_primaries bt709 -color_trc bt709 ";
        args += nvenc ? L"-c:v h264_nvenc -preset p5 -tune hq -rc vbr -cq 16 -b:v 0"
                      : L"-c:v libx264 -crf 16 -preset medium";
        args += L" -movflags +faststart \"" + partial.wstring() + L"\"";
        SECURITY_ATTRIBUTES sa{sizeof(sa), nullptr, TRUE};
        Handle reader;
        require(CreatePipe(&reader.value, &input.value, &sa, 0), "CreatePipe");
        require(SetHandleInformation(input.value, HANDLE_FLAG_INHERIT, 0), "Pipe inheritance");
        STARTUPINFOW si{};
        si.cb = sizeof(si);
        si.dwFlags = STARTF_USESTDHANDLES;
        si.hStdInput = reader.value;
        si.hStdOutput = GetStdHandle(STD_OUTPUT_HANDLE);
        si.hStdError = GetStdHandle(STD_ERROR_HANDLE);
        PROCESS_INFORMATION pi{};
        require(CreateProcessW(exe.c_str(), args.data(), nullptr, nullptr, TRUE, 0,
                               nullptr, nullptr, &si, &pi), "Start FFmpeg");
        process.value = pi.hProcess;
        CloseHandle(pi.hThread);
    }
    ~Encoder() {
        input.close();
        if (process.value) WaitForSingleObject(process.value, INFINITE);
    }
    bool finish() {
        input.close();
        require(WaitForSingleObject(process.value, INFINITE) == WAIT_OBJECT_0, "Wait for FFmpeg");
        DWORD code;
        require(GetExitCodeProcess(process.value, &code), "FFmpeg status");
        process.close();
        if (code) fprintf(stderr, "FFmpeg exit %lu\n", code);
        return code == 0;
    }
};

static bool render(Scene& scene, const std::string& mode, bool nvenc) {
    fs::create_directory("out");
    fs::path dir;
    do {
        dir = fs::path("out") / (mode + "-" + std::to_string(GetTickCount64()) + "-" +
                                std::to_string(GetCurrentProcessId()));
    } while (!fs::create_directory(dir));
    const auto partial = dir / "Aurelia.partial.mp4";
    const auto result = dir / "Aurelia.mp4";
    std::cout << (nvenc ? "h264_nvenc" : "libx264") << " -> " << dir.string() << std::endl;
    const DWORD size = scene.width * scene.height * 4;
    std::vector<BYTE> pixels(size);
    Encoder encoder(scene, nvenc, partial);
    for (UINT i = 0; i < scene.frames; ++i) {
        scene.draw(i, pixels.data());
        DWORD written = 0;
        if (!WriteFile(encoder.input.value, pixels.data(), size, &written, nullptr)) {
            DWORD error = GetLastError();
            fprintf(stderr, "Write frame %u failed: %lu\n", i, error);
            if (!encoder.finish() && (error == ERROR_BROKEN_PIPE || error == ERROR_NO_DATA)) return false;
            throw std::runtime_error("Frame write failed");
        }
        if (written != size) throw std::runtime_error("Incomplete frame write");
        if ((i+1)%30 == 0) std::cout << (i+1) << "/" << scene.frames << std::endl;
    }
    if (!encoder.finish()) return false;
    require(MoveFileW(partial.c_str(), result.c_str()), "Publish Aurelia.mp4");
    std::cout << "Saved " << result.string() << std::endl;
    return true;
}

int main(int argc, char** argv) try {
    const std::string mode = argc == 2 ? argv[1] : "";
    const bool smoke = mode == "smoke", full = mode == "final";
    if (!smoke && !full && mode != "landscape" && mode != "preview") {
        fprintf(stderr, "Usage: Aurelia.exe smoke|landscape|preview|final\n");
        return 2;
    }
    wchar_t path[32768];
    DWORD length = GetModuleFileNameW(nullptr, path, 32768);
    require(length && length < 32768, "Executable path");
    fs::current_path(fs::path(path).parent_path().parent_path());
    Scene scene(smoke ? 512 : full ? 3840 : 1280, smoke ? 216 : full ? 1620 : 540,
                smoke ? 30 : 360, smoke);
    if (render(scene, mode, true)) return 0;
    fprintf(stderr, "NVENC failed. Retrying from frame zero with libx264.\n");
    return render(scene, mode, false) ? 0 : 1;
} catch (const std::exception& ex) {
    fprintf(stderr, "Aurelia: %s\n", ex.what());
    return 1;
}
