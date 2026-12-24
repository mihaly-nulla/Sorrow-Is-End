#ifndef SGT_WEATHER_INCLUDED
#define SGT_WEATHER_INCLUDED

float4    _SGT_LandscapeSnowColor;// Global weather (used by close-range spawned objects & impostors)
float4    _SGT_WeatherPlanet;      // xyz = center, w = innerRadius
float4    _SGT_WeatherData;        // x = snowMinHeight, y = invSnowFalloff, z = rainIntensity, w = wetness
sampler2D _SGT_WeatherSnowMask;
float4x4  _SGT_WeatherSnowMat;
float     _SGT_WeatherSnowInvert;
float     _SGT_WeatherSnowShift;
float4    _SGT_WeatherSnowColor;
float4x4  _SGT_WeatherRipplesMatrixA;
float4x4  _SGT_WeatherRipplesMatrixB;
float4    _SGT_WeatherRipplesData; // x = strength, y = time, z = blend

float2 SGT_RainRipples(float2 uv, float time, float rain, float smoothness)
{
	float2 p0        = floor(uv - 0.5);
	float2 circles   = 0.0;
	float  maxRadius = lerp(0.055, 0.50, smoothness);
	float  sharpness = lerp(5.0,   16.0, smoothness);

	float s2         = smoothness * smoothness;
	float blend      = s2 * lerp(1.0, smoothness, 0.8);
	float rainScale  = lerp(1.6, 4.2, rain * rain) * lerp(0.28, 1.0, smoothness);
	float rainThresh = rain * 1.08;
	float invSplashR = rcp(maxRadius * 0.22);

	[unroll]
	for (int j = 0; j <= 1; ++j)
	{
		[unroll]
		for (int i = 0; i <= 1; ++i)
		{
			float2 pi = p0 + float2(i, j);
			float2 s  = frac(pi * float2(0.75487766, 0.56984029));
			s        += dot(s, s.yx + float2(19.19, 31.41));

			float tAnim = 2.1 * time + frac((s.x + s.y) * s.x);
			float t     = frac(tAnim);
			float2 q    = frac(s + floor(tAnim) * float2(0.61803399, 0.32471796));
			q          += dot(q, q.yx + float2(23.17, 17.83));

			float2 r      = abs(frac((q.xx + q.yx) * q.yx) * 2.0 - 1.0);
			float2 v      = (pi + 0.12 + 0.76 * r) - uv;
			float  invT   = 1.0 - t;
			float  invT2  = invT * invT;
			float  t2     = t * t;
			float  tApprox = t * (2.5 - 1.5 * t) * (1.5 - 0.5 * t2);
			float  expand = lerp(tApprox, 1.0 - invT2 * invT, smoothness);
			float  curRad = maxRadius * lerp(0.8, 1.2, r.x) * expand + 1e-4;
			float  invRad = rcp(curRad);

			float distSq  = dot(v, v);
			float invDist = rsqrt(distSq + 1e-10);
			float dist    = distSq * invDist;

			float domeX    = saturate(dist * invRad);
			float domeGrad = -(domeX * domeX * (3.0 - 2.0 * domeX)) * (1.0 - domeX) * 0.85;

			float diff     = dist - curRad;
			float d        = clamp(diff * sharpness, -1.0, 1.0);
			float w        = 1.0 - d * d;

			float phase    = clamp(diff * sharpness * 0.35014, -1.0, 0.0);
			float p2       = phase * phase;
			float trail    = 1.0 - p2 * (19.7392 - 64.939 * p2);
			float ringGrad = (-d * w * w) * lerp(1.0, trail, 0.45 * saturate(1.0 - dist * invRad));

			float splashX  = saturate(dist * invSplashR);
			float splashW  = 1.0 - splashX * splashX;
			float splash   = -splashX * (splashW * splashW) * saturate(1.0 - t * 3.5714) * 2.5;

			float profile  = lerp(domeGrad, ringGrad + splash, blend);
			float rnd      = frac(q.x + q.y);
			float mask     = saturate((rainThresh - rnd) * 12.5);
			float fade     = saturate(t * 33.3333) * invT2 * lerp(invT2, 1.0, smoothness);

			circles += v * (invDist * profile * fade * mask);
		}
	}

	return circles * rainScale;
}

float2 SGT_GetRipplesNormal(float3 worldPos, float intensity = 1.0, float smoothness = 1.0, float distFade = -1.0)
{
	float rain = saturate(_SGT_WeatherData.z * intensity);
	if (rain <= 0.001 || _SGT_WeatherRipplesData.x <= 0.001) return 0.0;

	if (distFade < 0.0)
	{
		distFade = 1.0 - smoothstep(0.02, 0.25, length(fwidth(worldPos)));
	}
	if (distFade <= 0.001) return 0.0;

	float2 posA = mul(_SGT_WeatherRipplesMatrixA, float4(worldPos, 1.0)).xy;
	float2 posB = mul(_SGT_WeatherRipplesMatrixB, float4(worldPos, 1.0)).xy;
	float2 nA   = SGT_RainRipples(posA, _SGT_WeatherRipplesData.y, rain, smoothness);
	float2 nB   = SGT_RainRipples(posB, _SGT_WeatherRipplesData.y, rain, smoothness);

	return lerp(nA, nB, _SGT_WeatherRipplesData.z) * (_SGT_WeatherRipplesData.x * intensity) * distFade;
}

float SGT_Asin(float x)
{
	return x + (x * x * x / 6.0) + ((3.0 * x * x * x * x * x) / 40.0);
}

float2 SGT_DirectionToEquirectangular3(float3 dir)
{
	float3 d = normalize(dir);
	return float2(atan2(d.z, d.x) / 6.28318530718 + 0.5, SGT_Asin(clamp(d.y, -1.0, 1.0)) / 3.14159265359 + 0.5);
}

void SGT_ApplyWeatherUpDot(float3 worldPos, float upDot, float oceanDist, float snowAltitudeFactor, inout float3 albedo, inout float3 normal, inout float smoothness, float flattenStrength = 0.60, float foliageWrap = 0.0, float3 snowColor = float3(-1.0, -1.0, -1.0))
{
	float camDist = distance(_WorldSpaceCameraPos, worldPos);
	if (oceanDist < 0.0 || (oceanDist > 0.0 && camDist > oceanDist)) return;

	float luminance = dot(albedo, float3(0.2126, 0.7152, 0.0722));
	float snowAlt   = saturate(snowAltitudeFactor);
	float wrapAlt   = saturate((snowAltitudeFactor - 1.0) * 0.5);

	#if _SGT_WEATHER_RAIN || _SGT_WEATHER_RAINANDSNOW
		float wet  = _SGT_WeatherData.w;
		float rain = saturate(_SGT_WeatherData.z);

		#if _SGT_WEATHER_RAINANDSNOW
			float rainAltitude = 1.0 - snowAlt;
		#else
			float rainAltitude = 1.0;
		#endif

		if (wet > 0.0001 || rain > 0.0001)
		{
			float distFade = 1.0 - smoothstep(5.0, 45.0, camDist);
			float baseMask = smoothstep(0.15, 0.70, upDot) * (distFade * distFade) * rainAltitude;
			float wetMask  = baseMask * wet;

			if (wetMask > 0.0001)
			{
				float wetGloss = lerp(0.88, 0.55, saturate(luminance * 1.2));
				smoothness     = lerp(smoothness, max(smoothness, wetGloss), wetMask);
			}

			if (baseMask > 0.0001)
			{
				float2 ripple = SGT_GetRipplesNormal(worldPos, 1.0, saturate(smoothness) * 0.5, 1.0) * baseMask;
				normal        = normalize(normal + float3(ripple.x, ripple.y, 0.0));
			}
		}
	#endif

	#if _SGT_WEATHER_SNOW || _SGT_WEATHER_RAINANDSNOW
		if (snowAlt > 0.0001)
		{
			float peakFactor = smoothstep(0.25, 0.85, snowAlt);
			float slopeMin   = lerp(lerp(0.95, 0.78, peakFactor), -0.35, wrapAlt);
			float slopeMax   = lerp(lerp(1.03, 0.94, peakFactor),  0.35, wrapAlt);
			float detail     = (luminance - 0.5) * 0.16 * (1.0 - wrapAlt * 0.5);
			float snowMask   = smoothstep(slopeMin, slopeMax, upDot + detail) * smoothstep(0.0, 0.08, snowAlt);

			snowMask = lerp(snowMask, smoothstep(0.25, 0.75, snowMask), wrapAlt);

			float3 snowBright = snowColor.x >= 0.0 ? snowColor : _SGT_WeatherSnowColor.rgb;
			float3 snowShadow = snowBright * float3(0.79, 0.85, 0.94);
			float3 snowAlbedo = lerp(snowShadow, snowBright, saturate(0.55 + (luminance - 0.5) * 0.45));

			albedo     = lerp(albedo, snowAlbedo, snowMask);
			normal     = normalize(lerp(normal, float3(0.0, 0.0, 1.0), snowMask * flattenStrength));
			smoothness = lerp(smoothness, 0.24, snowMask);
		}
	#endif
}

void SGT_ApplyWeather(float3 worldPos, float3 worldNormal, float oceanDist, inout float3 albedo, inout float3 normal, inout float smoothness, float foliageWrap = 0.0, float canopyHeight = 1.0, float snowAltitudeBias = 0.0)
{
	float3 radial   = worldPos - _SGT_WeatherPlanet.xyz;
	float  altitude = length(radial) - _SGT_WeatherPlanet.w;
	float  upDot    = dot(normalize(worldNormal), normalize(radial));

	#if _SGT_WEATHER_SNOW || _SGT_WEATHER_RAINANDSNOW
		float3 snowDir    = mul(_SGT_WeatherSnowMat, float4(worldPos, 1.0)).xyz;
		float2 snowUV     = SGT_DirectionToEquirectangular3(snowDir);
		snowUV.y          = saturate(snowUV.y + sign(snowDir.y) * _SGT_WeatherSnowShift);
		float  snowSample = tex2Dlod(_SGT_WeatherSnowMask, float4(snowUV, 0.0, 0.0)).r;
		snowSample        = lerp(snowSample, 1.0 - snowSample, _SGT_WeatherSnowInvert);

		float snowHeight  = _SGT_WeatherData.x * (1.0 - snowSample);
		float maxSnow     = 1.0 + saturate(foliageWrap) * 2.0;
		float snowFactor  = clamp((altitude - snowHeight) * _SGT_WeatherData.y + snowAltitudeBias, 0.0, maxSnow);
	#else
		float snowFactor = 0.0;
	#endif

	float wrapAlt = saturate((snowFactor - 1.0) * 0.5);

	if (wrapAlt > 0.0001)
	{
		float cardUp    = lerp(upDot, abs(upDot), wrapAlt);
		float wrappedUp = saturate(cardUp * 0.5 + 0.5) * lerp(0.55, 1.0, saturate(canopyHeight));
		upDot           = lerp(upDot, wrappedUp, wrapAlt);
	}

	SGT_ApplyWeatherUpDot(worldPos, upDot, oceanDist, snowFactor, albedo, normal, smoothness, lerp(0.60, 0.20, wrapAlt), saturate(foliageWrap));
}

#endif