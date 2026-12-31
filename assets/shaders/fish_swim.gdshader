shader_type canvas_item;
uniform float swim_speed : hint_range(0.0,30.0) = 0.0;
uniform float swim_amp : hint_range(0.0,0.12) = 0.022;
uniform float wave_freq : hint_range(1.0,12.0) = 5.5;
uniform float phase = 0.0;
uniform float shimmer_strength : hint_range(0.0,0.6) = 0.20;
uniform float countershade : hint_range(0.0,0.6) = 0.20;
uniform float sat_boost : hint_range(0.5,1.6) = 1.12;
uniform float contrast_boost : hint_range(0.8,1.5) = 1.07;
uniform float body_flex : hint_range(0.0,0.08) = 0.014;
uniform float caustic_scale : hint_range(1.0,30.0) = 14.0;
uniform float outline_width : hint_range(0.0,4.0) = 0.55;
uniform vec4 outline_color : source_color = vec4(0.01,0.09,0.18,0.45);
uniform float threat_amount : hint_range(0.0,1.0) = 0.0;
uniform vec4 threat_color : source_color = vec4(1.0,0.28,0.16,0.85);
uniform float flash_amount : hint_range(0.0,1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0,1.0,1.0,1.0);
uniform float hframes = 1.0;
uniform float vframes = 1.0;
uniform float frame_idx = 0.0;
varying vec4 v_mod;
void vertex(){v_mod=COLOR;}
float sc(sampler2D t,vec2 p,vec2 lo,vec2 hi){
    return (p.x<lo.x||p.x>hi.x||p.y<lo.y||p.y>hi.y)?0.0:texture(t,p).a;
}
void fragment(){
    vec2 g=vec2(max(1.0,hframes),max(1.0,vframes));
    float fi=floor(frame_idx+0.5);
    vec2 c=vec2(mod(fi,g.x),floor(fi/g.x));
    vec2 lo=c/g;vec2 hi=(c+1.0)/g;
    vec2 uv=clamp((UV-lo)*g,0.0,1.0);
    float sf=(g.x*g.y<1.5)?1.0:0.82;
    float tl=pow(max(0.0001,1.0-uv.x),1.55);
    float ag=TIME*swim_speed+phase-uv.x*wave_freq;
    vec2 lw=vec2(uv.x+sin(ag*2.0)*body_flex*0.14*sf*tl,uv.y+sin(ag)*swim_amp*sf*tl);
    vec2 wu=lo+lw/g;
    vec4 col=(lw.x>=0.0&&lw.x<=1.0&&lw.y>=0.0&&lw.y<=1.0)?texture(TEXTURE,wu):vec4(0.0);
    if(col.a>0.01){
        float d=smoothstep(0.62,0.06,uv.y);float b=smoothstep(0.46,0.94,uv.y);
        float c1=0.5+0.5*sin(uv.x*caustic_scale+uv.y*8.0+TIME*2.6+phase);
        float c2=0.5+0.5*cos(uv.x*(caustic_scale*0.65)-uv.y*12.0+TIME*1.9-phase*0.7);
        float lu=dot(col.rgb,vec3(0.299,0.587,0.114));
        col.rgb=clamp((mix(vec3(lu),col.rgb,sat_boost)-0.5)*contrast_boost+0.5,0.0,1.0);
        col.rgb*=mix(1.0,0.88,d*countershade);
        col.rgb+=vec3(0.07,0.20,0.26)*b*countershade*0.65;
        col.rgb+=vec3(0.58,0.90,1.0)*d*(0.32+0.95*c1*c2)*shimmer_strength*col.a;
        col.rgb=mix(col.rgb,threat_color.rgb,threat_amount*0.14);
        col.rgb=mix(col.rgb,flash_color.rgb,flash_amount);
        col*=v_mod;
    }else if(outline_width+threat_amount>0.01){
        vec2 px=TEXTURE_PIXEL_SIZE*(outline_width+threat_amount*1.5);
        vec2 p0=lo+TEXTURE_PIXEL_SIZE*0.5;vec2 p1=hi-TEXTURE_PIXEL_SIZE*0.5;
        float na=max(max(sc(TEXTURE,wu+vec2(px.x,0.0),p0,p1),sc(TEXTURE,wu-vec2(px.x,0.0),p0,p1)),max(sc(TEXTURE,wu+vec2(0.0,px.y),p0,p1),sc(TEXTURE,wu-vec2(0.0,px.y),p0,p1)));
        if(na>0.22){col=vec4(mix(outline_color.rgb,threat_color.rgb,threat_amount),mix(outline_color.a,threat_color.a,threat_amount)*na*v_mod.a);}
    }
    COLOR=col;
}
