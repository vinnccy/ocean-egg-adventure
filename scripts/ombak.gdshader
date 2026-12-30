shader_type spatial;
render_mode cull_disabled;

uniform float waktu = 0.0;
uniform vec3 warna : source_color = vec3(0.02, 0.09, 0.22);
uniform vec3 warna_puncak : source_color = vec3(0.12, 0.20, 0.42);

varying float jacobian;
varying float tinggi;
varying vec2 posisi;

// arah, amplitudo, panjang gelombang. Samakan dengan tinggi_ombak() di main.gd
void gelombang(vec2 d, float a, float L, vec2 p, inout vec3 geser,
		inout vec3 tx, inout vec3 tz) {
	d = normalize(d);
	float k = TAU / L;
	float f = k * (dot(d, p) - sqrt(9.8 / k) * waktu);
	float s = a * k * sin(f);
	float c = a * k * cos(f);
	geser += vec3(d.x * a * cos(f), a * sin(f), d.y * a * cos(f));
	tx += vec3(-d.x * d.x * s, d.x * c, -d.x * d.y * s);
	tz += vec3(-d.x * d.y * s, d.y * c, -d.y * d.y * s);
}

void vertex() {
	vec3 geser = vec3(0.0);
	vec3 tx = vec3(1.0, 0.0, 0.0);
	vec3 tz = vec3(0.0, 0.0, 1.0);
	posisi = VERTEX.xz;
	gelombang(vec2(1.0, 0.2), 0.20, 48.0, posisi, geser, tx, tz);
	gelombang(vec2(0.7, 0.7), 0.12, 30.0, posisi, geser, tx, tz);
	gelombang(vec2(-0.3, 1.0), 0.08, 24.0, posisi, geser, tx, tz);
	VERTEX += geser;
	NORMAL = normalize(cross(tz, tx));
	jacobian = tx.x * tz.z - tx.z * tz.x;
	tinggi = geser.y;
}

void fragment() {
	float riak = sin(posisi.x * 1.7 + waktu * 2.0) * sin(posisi.y * 2.3 - waktu * 1.6);
	float buih = smoothstep(0.965, 0.93, jacobian) * smoothstep(0.0, 0.8, riak);
	vec3 air = mix(warna, warna_puncak, smoothstep(-0.2, 0.4, tinggi));
	ALBEDO = mix(air, vec3(0.92), buih);
	ROUGHNESS = mix(0.15, 0.8, buih);
	METALLIC = 0.1;
	EMISSION = vec3(0.9, 0.35, 0.15) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.6;
}