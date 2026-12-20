cbuffer Frame : register(b0) { uint width, height, frame; float time; }
RWTexture2D<float4> outputImage : register(u0);

// Screen units are fractions of the vertical field of view, before the push-in.
static const float Horizon = -0.226;
static const float2 Sun = float2(0.285,-0.100);
static const float Lens = 1.28;

float2 Camera(float2 uv) {
    return (uv - 0.5) * float2(float(width)/height, -1) * (1.024 - time*0.004);
}

float Random(float2 p) {
    uint n = asuint(int(p.x))*0x9e3779b1u + asuint(int(p.y))*0x85ebca77u;
    n = (n^(n>>16))*0x7feb352du;
    n = (n^(n>>15))*0x846ca68bu;
    return float(n^(n>>16))*(1.0/4294967296.0);
}

float Noise(float2 p) {
    float2 a = floor(p), b = frac(p);
    b = b*b*(3-2*b);
    return lerp(lerp(Random(a),Random(a+float2(1,0)),b.x),
                lerp(Random(a+float2(0,1)),Random(a+1),b.x), b.y) - 0.5;
}

float Fractal(float2 p, int octaves) {
    float sum = 0, weight = 1;
    [loop] for(int i=0; i<octaves; i++) {
        sum += weight*Noise(p);
        p = float2(p.x*1.81-p.y, p.y*1.81+p.x) + 12.7;
        weight *= 0.52;
    }
    return sum;
}

float3 Sky(float2 q) {
    float d = length(q-Sun);
    float h = q.y-Horizon, t = saturate(1.28*h);
    float3 haze = lerp(float3(1.94,0.66,0.23),float3(0.17,0.105,0.21),sqrt(t));
    float lit = exp(-2.8*d);
    haze += lit*float3(3.7,1.60,0.51);

    // Thin streaks at altitude, then denser, wind-sheared layers below.
    float2 p = float2(q.x,0.8)/(h+0.42);
    float2 uv = float2(q.x*3-q.y*1.8, q.y*14 + 0.6*q.x);
    float silk = Fractal(uv + Fractal(uv*0.65,4) - time*0.012,6);
    haze *= 1.0 + silk*float3(0.76,0.53,0.3);
    float2 cirrus = float2(q.x*4-time*0.017, q.y*22-1.9*q.x*q.x);
    cirrus.y += 1.3*silk;
    float veils = Fractal(cirrus,6) + 0.29*silk;
    float3 purple = float3(0.235,0.085,0.138);
    haze = lerp(haze, purple, smoothstep(-0.23,0.43,veils)*0.91);
    haze += float3(0.78,0.19,0.072)*exp(-9*abs(veils+0.22));
    p = float2(p.x*3.6,p.y*14) - float2(0.029,0.003)*time;
    p.y += 1.35*Fractal(p*0.32,5);
    float cloud = Fractal(p,7) + silk*0.26 + h*0.51 - 0.32;
    float thickness = smoothstep(-0.28,0.37,cloud);
    float shade = smoothstep(-0.15,0.38,cloud + 0.5*Fractal(p+float2(0,0.31),5));
    float3 shadow = lerp(float3(0.38,0.126,0.127), float3(0.137,0.086,0.148), t);
    float3 ember = float3(1.55,0.44,0.215)*(0.65+lit*2 + silk*0.6);
    float3 color = lerp(haze, lerp(ember,shadow,shade), thickness*smoothstep(0.05,0.23,h));
    color += float3(1.37,0.51,0.16)*lit + float3(4.1,2.45,0.78)*exp(-d*10);
    color += float3(8,6,4)*exp(-abs(d-0.036)*74);
    return color + float3(75,67,58)*(1-smoothstep(0.034,0.039,d));
}

// Main summits, from distant to near. The turbulent ridges below break up each flank.
float Ridge(float x,int layer) {
    if(x<0) {
        if(layer==0) return max(0.181-abs(x+1.086)*0.49,0.134-abs(x+0.884)*0.56);
        if(layer==1) return max(0.115-abs(x+0.655)*0.63,0.111-abs(x+0.899)*0.38);
        return max(0.147-abs(x+1.21)*0.45,0.09-abs(x+0.95)*0.53);
    }
    if(layer==0) return max(0.089-abs(x-0.504)*0.26,0.216-abs(x-0.628)*0.8);
    if(layer==1) return max(0.112-abs(x-0.878)*0.38,0.288-abs(x-1.21)*0.68);
    float crest = min(0.267,0.317-abs(x-0.697)*1.31);
    return max(max(crest,0.249-abs(x-0.825)*1.39),
               max(0.239-abs(x-0.65)*1.18,0.161-abs(x-1.2)*0.31));
}

float3 Mountains(float2 q, float3 sky) {
    float h = q.y-Horizon;
    if(h>0.355 || (q.x>-0.37 && q.x<0.03)) return sky;
    float3 color = sky;
    float rim = exp(-length(q-Sun)*4.6);
    [loop] for(int i=0;i<3;i++) {
        float x = q.x;
        float ridge = Ridge(x,i);
        if(ridge<h-0.06) continue;
        float2 uv = float2(x,4.5+i);
        float rough = 0.16+0.84*smoothstep(0.0,0.10,ridge);
        ridge += rough*(0.072*Fractal(uv*11,7) + 0.011*Fractal(uv*94,4));
        if(ridge<h-0.002) continue;
        float2 rock = float2((x+0.25*h)*16,h*6) + 13*i;
        rock.x += 0.91*Fractal(rock*0.8,5) + 0.25*Fractal(rock*2,4);
        float grain = Fractal(rock*6,5);
        float face = Fractal(rock,6);
        float light = saturate(0.2 + 1.7*(face-Fractal(rock+float2(0.23,0),5))*sign(x));
        float3 stone = x<0 ? float3(0.013,0.016,0.031) : float3(0.079,0.026,0.026);
        stone *= 0.72 + face*0.51 + grain*0.28 + light*0.81;
        float3 mist = x<0 ? float3(0.10,0.073,0.095) : float3(0.25,0.085,0.048);
        float3 glow = float3(3.2,1.15,0.34)*rim;
        float air = (2-i)*0.37 + 0.12*exp(-h*17);
        stone += mist*air + glow*(air*air+0.044)*(1+0.41*light+0.2*grain);
        color = lerp(color,stone,smoothstep(-0.75,0.75,(ridge-h)*height));
    }
    return color;
}

float Reef(float2 p) {
    float r = 1.59 - length((p-float2(-8.83,13.59))*float2(1.06,0.86));
    r = max(r,0.78 - length(p-float2(-7.55,9.47)));
    r = max(r,0.42 - length(p-float2(-6.20,14.08))*0.66);
    r = max(r,0.26 - length(p-float2(1.86,13.41))*0.71);
    r = max(r,1.37 - length((p-float2(7.17,13.82))*float2(0.74,1)));
    r = max(r,1.04 - length((p-float2(3.85,10.21))*float2(1.25,1)));
    r = max(r,0.29 - length(p-float2(9.06,13.34)));
    r = max(r,0.135 - length(p-float2(-0.98,3.86)));
    if(r < -0.62) return r;
    float2 uv = float2(p.x+p.y*0.45,p.y-p.x*0.27);
    return r + 0.59*Fractal(uv*2.43,6) - 0.19*abs(Fractal(uv*4.7,4));
}

// Traverse the volcanic outcrops from front to back. Refine the first contact.
float3 Outcrops(float2 q, float3 bg, float tide) {
    if(q.y > Horizon+0.104) return bg;
    float2 slope = float2(q.x,q.y-Horizon)/Lens;
    float z = 3.6;
    [loop] for(int k=0;k<96;k++) {
        float2 p = float2(z*slope.x,z);
        float y = 1+z*slope.y;
        if(z>16 || y<tide-0.018) break;
        float gap = y - Reef(p);
        if(gap < 0.006) {
            float2 e = float2(0.054,0);
            float3 N = normalize(float3(Reef(p-e)-Reef(p+e),2*e.x,Reef(p-e.yx)-Reef(p+e.yx)));
            float3 V = normalize(-float3(slope,1));
            float3 L = normalize(float3(Sun.x,Sun.y-Horizon,Lens));
            float wet = exp(-max(0,y)*11);
            float spec = pow(saturate(dot(reflect(-V,N),L)),28);
            float direct = saturate(dot(N,L));
            float3 basalt = float3(0.011,0.009,0.014) * (0.72+0.44*Fractal(p*48,4));
            basalt += float3(0.015,0.014,0.023)*saturate(N.y)*saturate(N.y);
            basalt += float3(1,0.55,0.21)*(direct*direct*0.061 + spec*(0.12+0.32*wet));
            basalt += float3(0.017,0.042,0.05)*wet;
            return lerp(bg,basalt,smoothstep(-0.012,0.006,y-tide));
        }
        z += max(0.015,gap*0.37);
    }
    return bg;
}

// Dispersive wave spectrum. Fade frequencies finer than the projected pixel.
float2 Waves(float2 p, float depth) {
    float2 slope = 0, direction = float2(0.692,0.722);
    float k = 4.6;
    float footprint = Lens/(height*depth*depth);
    [loop] for(int j=0;j<22;j++) {
        float phase = k*dot(direction,p) - time*sqrt(1.43*k) + j*13.7;
        float a = rsqrt(1+0.023*j)*(1-smoothstep(0.8,4,k*footprint*(0.35+abs(direction.y))));
        float s,c;
        sincos(phase,s,c);
        slope += direction*a*c*(1+0.31*s);
        p -= direction*(0.36*s/k);
        direction = float2(-0.737*direction.x-0.676*direction.y,0.676*direction.x-0.737*direction.y);
        k *= 1.216;
    }
    float2 uv = float2(p.x*depth*54, log(depth+0.019)*103);
    uv += float2(time*0.73,time*2.4);
    float ripple = Fractal(uv*float2(0.73,1.14),3);
    float2 wind = float2(Noise(uv),ripple) + 0.37*Noise(uv*float2(2.1,1.2)-time);
    return (slope*float2(0.024,0.022) + wind*float2(0.063,0.082))*smoothstep(0,0.025,depth);
}

float3 Ocean(float2 q, float tide) {
    float d = max(0.001,Horizon-q.y);
    float2 p = float2(q.x,Lens)/d;
    float2 slope = Waves(p,d);
    float3 I = normalize(float3(q.x,-d,Lens));
    float3 N = normalize(float3(-slope.x,1,-slope.y));
    float3 R = reflect(I,N);
    float2 uv = R.xy*Lens/max(R.z,0.33);
    float grazing = saturate(-dot(I,N));
    float dx = uv.x-Sun.x;
    float lit = exp(-abs(dx)*2.7);
    float3 sunset = lerp(float3(0.79,0.36,0.24), float3(1.79,0.96,0.48),lit);
    sunset *= saturate(1.21-abs(uv.y)*2.35);
    sunset *= 0.92+0.36*Noise(uv*float2(9,19)-time*0.035);
    float ridge = max(Ridge(uv.x,0),max(Ridge(uv.x,1),Ridge(uv.x,2)));
    float mountain = smoothstep(-0.16,0.16,ridge-abs(uv.y));
    float3 reflection = lerp(sunset,float3(0.037,0.025,0.041)+float3(0.35,0.13,0.05)*lit,mountain);
    float3 water = lerp(float3(0.01,0.039,0.048),reflection,0.07+0.77*pow(1-grazing,4));
    float blur = 0.029+0.012*saturate(0.06/d);
    float2 delta = float2(dx,uv.y-(Sun.y-Horizon));
    float glint = exp(-dot(delta,delta)/(blur*blur));
    water += float3(1,0.72,0.38)*(glint*16 + exp(-abs(dx)*23)*0.81);
    if(d<0.069) {
        float2 mirrored = float2(q.x+0.53*slope.x,Horizon+d+abs(slope.y)*0.29);
        float3 coast = Mountains(mirrored,float3(1.64,0.65,0.21)+lit*float3(2.6,1.3,0.48));
        water = lerp(water,coast,exp(-d*102)*0.94);
    }
    if(d>0.052) {
        float bank = Reef(p*(1-tide));
        float shadow = max(smoothstep(-0.61,0,bank),smoothstep(-1.55,0.32,Reef(p+float2(0.17,1.04)+slope*6)));
        water = lerp(water,float3(0.008,0.032,0.042)*(0.86+slope.y*4),shadow);
        float froth = Fractal(p*9+time*0.64,4);
        water += float3(0.51,0.65,0.7)*exp(-abs(bank+tide+0.091)*8)*smoothstep(-0.17,0.49,froth+3*tide);
    }
    return water;
}

float3 Landscape(float2 p) {
    float tide = 0.014*sin(time*2.6 + 16*p.x);
    float3 bg;
    [branch] if(p.y<Horizon) bg = Ocean(p,tide);
    else bg = Mountains(p,Sky(p));
    return Outcrops(p,bg,tide)*(1-0.203*dot(p,p));
}

// The orrery uses a local telephoto projection scaled by the landscape camera.
static const float Tau = 6.283185307;
static const float2 Center = float2(-0.261,0.019);
static const float Scale = 0.32;
static const float Globe = 0.446;
static const float3 KeyLight = float3(0.447214,-0.089443,0.889944);

float2 Turn(float2 p,float angle) {
    float c=cos(angle),s=sin(angle);
    return float2(c*p.x-s*p.y,s*p.x+c*p.y);
}

struct Hoop {
    float3 u,v,axis;
    float radius,band,rim,spin;
};

Hoop Mount(float radius,float band,float rim,float roll,float cosine,float spin) {
    Hoop h=(Hoop)0;
    h.u = float3(cos(roll),sin(roll),0);
    h.axis = float3(-h.u.y,h.u.x,0)*sqrt(1-cosine*cosine)+float3(0,0,cosine);
    h.v = cross(h.axis,h.u);
    h.radius=radius; h.band=band; h.rim=rim; h.spin=spin;
    return h;
}

Hoop Armillary(int i) {
    float t = time-6;
    Hoop h=Mount(0.605,0.005,0.006,-0.16-0.106*t,0.858+0.12*sin(t*0.45),0.21*t);
    if(i==0) h=Mount(0.971,0.027,0.038,0.24+0.046*t,0.986-0.007*sin(0.27*t),0.074*t);
    if(i==1) h=Mount(0.847,0.013,0.022,-0.436+0.054*t,0.624+0.116*sin(t*0.31),-0.119*t);
    if(i==2) h=Mount(0.795,0.007,0.009,-0.436+0.054*t,0.624+0.116*sin(t*0.31),-0.119*t);
    if(i==3) h=Mount(0.758,0.012,0.016,0.49-0.083*t,0.923+0.069*sin(0.37*t),0.22*t);
    if(i==4) h=Mount(0.655,0.007,0.008,0.15+0.154*t,0.946-0.047*cos(0.27*t),-0.18*t);
    return h;
}

struct Surface {
    float z;
    float3 normal;
    float angle,across,axial;
    int id;
};

void SphereHit(float2 xy,float3 center,float radius,int id,inout Surface hit) {
    float2 d = xy-center.xy;
    float disc = radius*radius-dot(d,d);
    if(disc<0) return;
    float z = -sqrt(disc);
    if(center.z+z>=hit.z) return;
    hit.z=center.z+z;
    hit.normal=float3(d,z)/radius;
    hit.id=id;
}

// A rounded rectangular cross section with a pair of raised beads.
float Section(float2 p,float2 size) {
    float bevel = 0.58*min(size.x,size.y);
    float2 q = abs(p)-size+bevel;
    float base = length(max(q,0))+min(max(q.x,q.y),0)-bevel;
    float bead = length(abs(p)-size*float2(0.65,0.84))-size.x*0.29;
    return min(base,bead);
}

void RingHit(float2 xy,Hoop h,int id,inout Surface hit) {
    float a = dot(xy,h.u.xy);
    if(abs(a)>h.radius+h.band) return;
    float z0 = -dot(xy,h.axis.xy)/h.axis.z;
    float b = dot(xy,h.v.xy)+z0*h.v.z;
    float start = h.rim*1.18/h.axis.z;
    if(abs(length(float2(a,b))-h.radius)>h.band+abs(h.v.z)*start || z0-start>hit.z) return;
    float2 size=float2(h.band,h.rim);
    float dz=-start;
    [loop] for(int j=0;j<22;j++) {
        if(dz>start || z0+dz>=hit.z) break;
        float2 ab=float2(a,b+dz*h.v.z);
        float2 p=float2(length(ab)-h.radius,dz*h.axis.z);
        float dist=Section(p,size);
        if(dist<0.00012) {
            float2 e=float2(0.00013,0);
            float2 n=normalize(float2(Section(p+e,size)-Section(p-e,size),
                                      Section(p+e.yx,size)-Section(p-e.yx,size)));
            hit.z=z0+dz;
            hit.normal=n.x*normalize(ab.x*h.u+ab.y*h.v)+n.y*h.axis;
            hit.id=id;
            hit.angle=atan2(ab.y,ab.x)-h.spin;
            hit.across=p.x/h.band;
            hit.axial=p.y/h.rim;
            break;
        }
        dz+=dist;
    }
}

float3 Moon(int i) {
    float t=time-6;
    float phase = i==0 ? 3.06+t*0.081 : -0.18-t*0.48;
    float2 p = float2(cos(phase),sin(phase));
    return (i==0 ? 1.26 : 0.704)*float3(Turn(p*float2(1,0.41),i==0?-0.063:0.41), -p.y*0.912);
}

float Eclipse(float3 p,int id) {
    float3 q=p+KeyLight*0.003;
    float lit=1;
    if(id!=6 && dot(q,KeyLight)<0)
        lit=smoothstep(Globe-0.074,Globe+0.066,length(cross(q,KeyLight)));
    [loop] for(int i=0;i<6;i++) {
        if(id==i) continue;
        Hoop h=Armillary(i);
        float c=dot(KeyLight,h.axis);
        float t=-dot(q,h.axis)/max(0.05,c);
        if(t>0) {
            float gap=abs(length(q+t*KeyLight)-h.radius);
            float softness=0.014+0.084*t;
            float occluder=h.band+h.rim*sqrt(saturate(1-c*c))/max(c,0.05);
            lit*=1-saturate(occluder/softness)*(1-smoothstep(occluder-softness,occluder+softness,gap));
        }
    }
    return lit;
}

float3 Lacquer(float3 n,float3 r,float lit) {
    float cloud=0.5+0.5*cos(r.y*23+r.x*3+0.08*time);
    float3 sky=lerp(float3(0.016,0.011,0.028),float3(0.72,0.28,0.16),smoothstep(0.06,0.38,r.y));
    sky*=0.41+cloud*0.59;
    float shine=saturate(dot(r,KeyLight));
    sky+=float3(3.7,2.42,0.92)*exp(-abs(r.y+0.068)*21)*(0.06+0.94*saturate(r.z));
    sky+=float3(1,0.76,0.38)*lit*(49*pow(shine,310)+3.4*pow(shine,12));
    sky+=float3(5.1,3.34,1.84)*pow(saturate(dot(r,float3(-0.83,0.4,-0.38))),18);
    return sky*(0.84+0.16*n.y);
}

float Gauge(float cycles,float spread) {
    return 1-smoothstep(spread*0.5,spread,abs(frac(cycles+0.5)-0.5));
}

float3 Metalwork(Surface h,float3 p,float3 sky,float lit) {
    float a=h.angle/Tau;
    float x=abs(h.across);
    float engraving=Gauge(a*144,0.15)*smoothstep(0.22,0.36,h.across);
    engraving=max(engraving,Gauge(a*36,0.059)*smoothstep(-0.43,-0.36,h.across));
    float channel=smoothstep(0.3,0.48,x)*(1-smoothstep(0.52,0.59,x));
    float side=smoothstep(0.86,0.99,x);
    float rail=exp(-abs(abs(h.axial)-0.43)*15)*side;
    engraving*=1-side*0.63;
    float grain=Noise(float2(a*554,h.across*18));
    float3 gold=h.id==0 ? float3(0.59,0.237,0.077) : float3(1.0,0.56,0.147);
    gold=lerp(gold,float3(1,0.62,0.252),smoothstep(0.53,0.67,x));
    float direct=saturate(dot(h.normal,KeyLight))*lit;
    float3 surface=gold*(sky*(0.32+0.68*lit)+0.027+direct*0.33);
    float glimmer=pow(abs(cos(h.angle-2.61+0.16*(time-6))),37);
    float edge=exp(-abs(x-0.68)*9);
    float3 tangent=normalize(cross(Armillary(h.id).axis,p));
    float sheen=pow(saturate(1-abs(dot(tangent,normalize(KeyLight-float3(0,0,1))))),14);
    surface*=1-side*0.33;
    surface+=gold*(0.19+glimmer*10.1)*(edge+rail)*(0.46+0.54*lit);
    surface+=float3(1,0.71,0.31)*(sheen*(0.17+(edge+rail)*9.1)+glimmer*(0.088+edge*0.55))*lit;
    surface*=1-0.73*max(channel,engraving)+0.11*grain;
    if(h.id==0) {
        float2 uv=float2((frac(a*24+0.5)-0.5)*9.4,h.across);
        float inlay=abs(uv.x)*0.59+abs(uv.y);
        float borders=exp(-abs(inlay-0.43)*13);
        float3 jewel=float3(0.007,0.028,0.053)*(1+sky)+gold*(borders+0.43*Gauge(inlay,0.15));
        surface=lerp(surface,jewel,1-smoothstep(0.46,0.53,inlay));
    }
    return surface;
}

float3 Atlas(Surface hit,float3 sky,float lit) {
    float3 n=hit.normal;
    n.xy=Turn(n.xy,0.173);
    n.yz=Turn(n.yz,0.141);
    float2 ll=float2(atan2(n.x,-n.z)+0.16*(time-6),asin(clamp(n.y,-1,1)));
    float2 uv=ll*float2(2.65,3.3)+float2(9.83,5.87);
    uv+=0.67*float2(Fractal(uv,4),Fractal(uv.yx+8,4));
    float relief=Fractal(uv,6)+0.33*Fractal(uv*5,4);
    float land=smoothstep(0.137,0.192,relief);
    float coast=exp(-abs(relief-0.165)*24);
    float filigree=max(Gauge(ll.x*24/Tau,0.031),Gauge(ll.y*24/Tau,0.031));
    float3 blue=lerp(float3(0.002,0.004,0.024),float3(0.004,0.064,0.236),
                     saturate(0.49+0.45*hit.normal.y+0.29*Fractal(uv*1.5,5)));
    float grain=0.78+0.41*Noise(ll*95);
    float3 gold=float3(1,0.515,0.123)*grain;
    float3 color=blue*(0.57+0.73*lit)+sky*0.018;
    color=lerp(color,gold*(0.11+0.42*sky)*(0.54+0.46*lit),land);
    color+=gold*(0.66*coast+0.142*filigree);
    float belt=1-smoothstep(0.062,0.072,abs(n.y));
    float markings=Gauge(ll.x*100/Tau,0.18)*smoothstep(-0.03,0.03,n.y);
    float3 brass=gold*(0.18+sky)*(1-0.69*markings);
    color=lerp(color,brass,belt);
    color+=gold*Gauge(abs(n.y)-0.062,0.012)*0.65;
    float grazing=pow(saturate(1+hit.normal.z),3);
    float shine=saturate(dot(hit.normal,float3(-0.35,0.66,-0.662)));
    float light=saturate(0.41+0.71*hit.normal.y+0.25*hit.normal.x);
    color*=0.205+0.91*light;
    color+=float3(0.17,0.21,0.28)*pow(shine,46);
    return color+sky*grazing*0.39+gold*grazing*0.22;
}

float3 Instrument(float2 xy,float3 background) {
    Surface h=(Surface)0;
    h.z=2;
    SphereHit(xy,0,Globe,6,h);
    SphereHit(xy,Moon(0),0.064,7,h);
    SphereHit(xy,Moon(1),0.036,8,h);
    [loop] for(int i=0;i<6;i++) RingHit(xy,Armillary(i),i,h);
    if(h.z>1.5) return background;
    float3 p=float3(xy,h.z);
    float lit=Eclipse(p,h.id);
    float3 r=reflect(float3(0,0,1),h.normal);
    float3 sky=Lacquer(h.normal,r,lit);
    if(h.id==6) return Atlas(h,sky,lit);
    if(h.id>6) {
        float band=1-smoothstep(0.067,0.129,abs(h.normal.y+0.25*h.normal.x));
        float3 iron=lerp(float3(0.074,0.063,0.074),float3(1,0.49,0.15),band);
        float3 rim=float3(1,0.53,0.17)*pow(saturate(1+h.normal.z),2)*saturate(0.5+h.normal.x);
        return iron*(sky+0.12+0.29*saturate(h.normal.y))+rim;
    }
    return Metalwork(h,p,sky,lit);
}

[numthreads(8,8,1)]
void CSMain(uint3 p : SV_DispatchThreadID) {
    if(p.x>=width || p.y>=height) return;
    float2 uv = (p.xy+0.5)/float2(width,height);
    float2 screen=Camera(uv);
    float3 bg=max(0,Landscape(screen));
    float2 xy=(screen-Center)/Scale;
    float3 color=0;
    [branch] if(dot(xy,xy)<1.033 || length(xy-Moon(0).xy)<0.078) {
        [loop] for(uint j=0;j<8;j++) {
            float2 delta=float2((j*3+2)&7,j)*0.125-0.4375;
            float3 sampleColor=max(0,Instrument((Camera(uv+delta/float2(width,height))-Center)/Scale,bg));
            color+=0.125*sampleColor/(1+sampleColor);
        }
    } else color=bg/(1+bg);
    color=pow(color,1.0/2.2);
    outputImage[p.xy] = float4(color,1);
}
