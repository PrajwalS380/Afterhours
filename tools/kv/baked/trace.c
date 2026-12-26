// Follows the light round a place (K-50). ./trace IN OUT RAYS
// IN: int32 corners, points, lamps; then per corner: float[3] at, float[3] out, float[3] thrown back, float[3] own light, int32 point;
// per lamp: float[3] at, float[3] colour × candela, float radius, float kind (1: only downwards, 2: the moon, `at` is the way to it, seen only through a window,
// 3: the open sky, 4: the moon for a place without a roof)
// OUT: float[3] for each point: light that reaches it (1 = one candela from one metre)
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z; } V;
typedef struct { V p, n, a, e; int id; } C;
typedef struct { V p, c; float r, hood; } L;
typedef struct { V lo, hi; int l, r, from, n; } B;
static C *c; static L *la; static B *b; static int *ix; static int nc, np, nl, nt, nb, rays;
static V open_; static float *sum; static V *mid;
static V sub(V a, V b) { return (V){a.x - b.x, a.y - b.y, a.z - b.z}; }
static V add(V a, V b) { return (V){a.x + b.x, a.y + b.y, a.z + b.z}; }
static V mul(V a, float k) { return (V){a.x * k, a.y * k, a.z * k}; }
static V tim(V a, V b) { return (V){a.x * b.x, a.y * b.y, a.z * b.z}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return (V){a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static V norm(V a) { float l = sqrtf(dot(a, a)); return l > 0 ? mul(a, 1 / l) : (V){0, 1, 0}; }
static float ax(V v, int k) { return k == 0 ? v.x : k == 1 ? v.y : v.z; }
static int cmpk; static int cmp(const void *a, const void *b_) { float d = ax(mid[*(int *)a], cmpk) - ax(mid[*(int *)b_], cmpk); return (d > 0) - (d < 0); }
static int build(int from, int n) {
	int me = nb++; V lo = {1e9, 1e9, 1e9}, hi = {-1e9, -1e9, -1e9};
	for (int i = from; i < from + n; i++) for (int k = 0; k < 3; k++) { V p = c[ix[i] * 3 + k].p;
		lo.x = fminf(lo.x, p.x); lo.y = fminf(lo.y, p.y); lo.z = fminf(lo.z, p.z); hi.x = fmaxf(hi.x, p.x); hi.y = fmaxf(hi.y, p.y); hi.z = fmaxf(hi.z, p.z); }
	b[me].lo = lo; b[me].hi = hi; b[me].from = from; b[me].n = n; b[me].l = -1;
	if (n > 4) { V d = sub(hi, lo); cmpk = d.x > d.y && d.x > d.z ? 0 : d.y > d.z ? 1 : 2; qsort(ix + from, n, sizeof(int), cmp);
		int l = build(from, n / 2), r = build(from + n / 2, n - n / 2); b[me].l = l; b[me].r = r; b[me].n = 0; }
	return me;
}
static int hit(V o, V d, float most, float *tt, int any) {
	int st[64], s = 0, best = -1; st[s++] = 0; V inv = {1 / (fabsf(d.x) < 1e-9 ? 1e-9f : d.x), 1 / (fabsf(d.y) < 1e-9 ? 1e-9f : d.y), 1 / (fabsf(d.z) < 1e-9 ? 1e-9f : d.z)};
	while (s) { B *q = &b[st[--s]]; float t0 = 0, t1 = most;
		for (int k = 0; k < 3; k++) { float a = (ax(q->lo, k) - ax(o, k)) * ax(inv, k), e = (ax(q->hi, k) - ax(o, k)) * ax(inv, k); t0 = fmaxf(t0, fminf(a, e)); t1 = fminf(t1, fmaxf(a, e)); }
		if (t0 > t1 * 1.00001f + 1e-5f) continue;
		if (q->l >= 0) { st[s++] = q->l; st[s++] = q->r; continue; }
		for (int i = q->from; i < q->from + q->n; i++) { int t = ix[i]; V a = c[t * 3].p, e1 = sub(c[t * 3 + 1].p, a), e2 = sub(c[t * 3 + 2].p, a), h = cross(d, e2); float det = dot(e1, h);
			if (fabsf(det) < 1e-12f) continue; float f = 1 / det; V w = sub(o, a); float u = f * dot(w, h); if (u < 0 || u > 1) continue; V g = cross(w, e1); float v = f * dot(d, g); if (v < 0 || u + v > 1) continue;
			float x = f * dot(e2, g); if (x > 1e-4f && x < most) { most = x; best = t; if (any) return t; } } }
	*tt = most; return best;
}
typedef struct { unsigned long s; } R;
static float rnd(R *r) { r->s ^= r->s << 13; r->s ^= r->s >> 7; r->s ^= r->s << 17; return (r->s >> 40) / 16777216.0f; }
static V lamps(V p, V n, R *r) {
	V o = {0, 0, 0}; float t;
	for (int i = 0; i < nl; i++) { V q = la[i].p;
		if (la[i].hood > 2.5f && la[i].hood < 3.5f) continue;
		if (la[i].hood > 1.5f) { q = norm(add(q, mul((V){rnd(r) - .5f, rnd(r) - .5f, rnd(r) - .5f}, la[i].r * 2))); float k = dot(q, n); if (k > 0) { int h = hit(p, q, 1e6, &t, 0); if (la[i].hood > 3.5f ? h < 0 : h >= 0 && c[h * 3].e.x + c[h * 3].e.y + c[h * 3].e.z > 0) o = add(o, mul(la[i].c, k)); } continue; } float a = rnd(r) * 6.2831853f, z = rnd(r) * 2 - 1, s = sqrtf(1 - z * z); q = add(q, mul((V){s * cosf(a), z, s * sinf(a)}, la[i].r));
		V d = sub(q, p); float l2 = dot(d, d), l = sqrtf(l2); d = mul(d, 1 / l); float k = dot(d, n); if (k <= 0) continue;
		if (la[i].hood > 0) { float w = d.y; k *= w <= 0.05f ? 0 : w > 0.35f ? 1 : (w - 0.05f) / 0.3f; if (k <= 0) continue; }
		k /= l2 > 0.04f ? l2 : 0.04f; float w_ = k * (la[i].c.x + la[i].c.y + la[i].c.z) / 0.5f; if (w_ < 1) { if (rnd(r) > w_) continue; k /= w_; }      // weak ones only now and then, but then with more weight
		
		if (hit(p, d, l - 0.02f, &t, 1) >= 0) continue; o = add(o, mul(la[i].c, k)); }
	return o;
}
static V sky(V n, R *r) { float u = rnd(r), a = rnd(r) * 6.2831853f, s = sqrtf(u); V t = norm(cross(fabsf(n.y) < 0.9f ? (V){0, 1, 0} : (V){1, 0, 0}, n)), q = cross(n, t); return norm(add(add(mul(t, s * cosf(a)), mul(q, s * sinf(a))), mul(n, sqrtf(1 - u)))); }
static int next_; static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER; static int *first, *nextc;
static void *work(void *_) { (void)_; for (;;) { pthread_mutex_lock(&mu); int a = next_; next_ += 64; pthread_mutex_unlock(&mu); if (a >= np) return 0;
	for (int i = a; i < a + 64 && i < np; i++) { R r = {(unsigned long)i * 2654435761UL + 88172645463325252UL}; for (int k = 0; k < 8; k++) rnd(&r); int m = 0, list[256]; for (int q = first[i]; q >= 0 && m < 256; q = nextc[q]) list[m++] = q; if (!m) continue; V o = {0, 0, 0};
		for (int k = 0; k < rays; k++) { int q = list[k % m], t = q / 3; float u = rnd(&r) * 0.42f, v = rnd(&r) * 0.42f; V p0 = c[q].p, p1 = c[t * 3 + (q + 1 - t * 3) % 3].p, p2 = c[t * 3 + (q + 2 - t * 3) % 3].p; u += 0.03f; v += 0.03f;
			V p = add(p0, add(mul(sub(p1, p0), u), mul(sub(p2, p0), v))), n = c[q].n; p = add(p, mul(n, 0.004f)); V got = lamps(p, n, &r), w = {1, 1, 1};
			for (int z = 0; z < 4; z++) { V d = sky(n, &r); float x; int h = hit(p, d, 1e6, &x, 0); if (h < 0) { if (d.y > -0.05f) got = add(got, tim(w, open_)); break; } C *f = &c[h * 3]; got = add(got, tim(w, f->e)); if (f->e.x + f->e.y + f->e.z > 0) break;
				w = tim(w, f->a); p = add(p, mul(d, x)); n = norm(cross(sub(c[h * 3 + 1].p, f->p), sub(c[h * 3 + 2].p, f->p))); if (dot(n, d) > 0) n = mul(n, -1); p = add(p, mul(n, 0.003f)); got = add(got, tim(w, lamps(p, n, &r))); }
			o = add(o, got); }
		sum[i * 3] = o.x / rays; sum[i * 3 + 1] = o.y / rays; sum[i * 3 + 2] = o.z / rays; } } }
int main(int n, char **v) { (void)n; FILE *f = fopen(v[1], "rb"); int h[3]; if (!f || fread(h, 4, 3, f) != 3) return 1; nc = h[0]; np = h[1]; nl = h[2]; rays = atoi(v[3]); nt = nc / 3;
	c = malloc(sizeof(C) * nc); la = malloc(sizeof(L) * nl); if (fread(c, sizeof(C), nc, f) != (size_t)nc || fread(la, sizeof(L), nl, f) != (size_t)nl) return 2; fclose(f);
	for (int i = 0; i < nl; i++) if (la[i].hood > 2.5f && la[i].hood < 3.5f) open_ = la[i].c;
	ix = malloc(4 * nt); mid = malloc(sizeof(V) * nt); b = malloc(sizeof(B) * nt * 2); for (int i = 0; i < nt; i++) { ix[i] = i; mid[i] = mul(add(add(c[i * 3].p, c[i * 3 + 1].p), c[i * 3 + 2].p), 1 / 3.f); } build(0, nt);
	sum = calloc(np * 3, 4); first = malloc(4 * np); nextc = malloc(4 * nc); for (int i = 0; i < np; i++) first[i] = -1; for (int i = 0; i < nc; i++) { if (c[i].id < 0) continue; nextc[i] = first[c[i].id]; first[c[i].id] = i; }
	pthread_t t[4]; for (int i = 0; i < 4; i++) pthread_create(&t[i], 0, work, 0); for (int i = 0; i < 4; i++) pthread_join(t[i], 0); f = fopen(v[2], "wb"); fwrite(sum, 12, np, f); fclose(f); return 0; }
