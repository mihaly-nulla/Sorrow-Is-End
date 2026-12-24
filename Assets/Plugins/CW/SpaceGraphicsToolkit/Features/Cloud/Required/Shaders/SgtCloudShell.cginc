#ifndef SGT_CLOUD_SHELL_INCLUDED
#define SGT_CLOUD_SHELL_INCLUDED

float     _SGT_HasVolumetricClouds;
float4x4  _SGT_WorldToCloud;
float4x4  _SGT_CloudToWorld;
float4    _SGT_CloudRadius;
float4    _SGT_CloudSize;
float4    _SGT_CloudDetail;
sampler2D _SGT_CloudCoverageTex;
float     _SGT_CloudDensity;
float4    _SGT_CloudColor;
float4    _SGT_CloudColor2;
float4    _SGT_CloudAmbientTint;
float4    _SGT_CloudScatteringColor;
float4    _SGT_CloudShadowData;
float4    _SGT_CloudsBiasK;
float4    _SGT_CloudsRise0;
float4    _SGT_CloudsRise1;
float4    _SGT_CloudsFall0;
float4    _SGT_CloudsFall1;
float4    _SGT_CloudsDensities;
float4    _SGT_CloudsBounds0;
float4    _SGT_CloudsBounds1;
float4    _SGT_CloudsBrightness0;
float4    _SGT_CloudsBrightness1;
float4    _SGT_CloudsSamples0;
float4    _SGT_CloudsSamples1;
float4x4  _SGT_CloudsSampleChannels;

struct SGT_PhaseParams
{
	float4 k;
	float4 oneMinusKSq;
	float4 weightedDensity;
};

SGT_PhaseParams SGT_PreparePhaseParams(float density)
{
	SGT_PhaseParams p;
	float  gBase      = lerp(0.88f, 0.76f, density);
	float4 g          = float4(-0.12f, gBase * 0.45f, gBase * 0.82f, gBase);
	float4 w          = lerp(float4(0.01f, 0.05f, 0.18f, 0.76f), float4(0.04f, 0.10f, 0.22f, 0.64f), density);
	p.weightedDensity = w * (density * rcp(dot(w, 1.0f)));
	p.k               = 1.55f * g - 0.55f * g * g * g;
	p.oneMinusKSq     = 1.0f - p.k * p.k;
	return p;
}

float SGT_EvalShellScattering(float cosTheta, SGT_PhaseParams p)
{
	float4 denom = max(1e-3f, 1.0f + p.k * cosTheta);
	float4 base  = p.oneMinusKSq * rcp(denom * denom);
	float4 phase = base * lerp(0.86f, 1.0f, saturate(base));
	return dot(phase, p.weightedDensity);
}

float3 SGT_EvalLayerHeightDensity3(float3 h)
{
	float3 h4   = saturate(h);
	h4         *= rcp(_SGT_CloudsBiasK.x * (1.0f - h4) + 1.0f);
	float3 rise = smoothstep(_SGT_CloudsRise0.x, _SGT_CloudsRise1.x, h4);
	float3 fall = smoothstep(_SGT_CloudsFall0.x, _SGT_CloudsFall1.x, h4);
	return rise * fall * _SGT_CloudsDensities.x;
}

float3 SGT_EvalLayerBrightness3(float3 h)
{
	float  invSpan = rcp(max(0.0001f, _SGT_CloudsBounds1.x - _SGT_CloudsBounds0.x));
	float3 lt      = 1.0f - saturate((h - _SGT_CloudsBounds0.x) * invSpan);
	return lerp(_SGT_CloudsBrightness0.x, _SGT_CloudsBrightness1.x, 1.0f - lt * lt);
}

// Returns: x = rawAlpha, y = effectiveBrightness, z = effectivePowderFactor, w = weightedHitT
float4 SGT_IntegrateShellColumn(float remappedCov, float rPosSq, float rDotD2, float tStart, float tEnd, float rInner, float stepLen, float powderWeight)
{
	float  pathLen      = tEnd - tStart;
	float  invThickness = rcp(max(1e-5f, 1.0f - rInner));
	float  fadeLoss     = 0.5f * min(pathLen, max(0.001f, stepLen));
	float  effPathRatio = saturate((pathLen - fadeLoss) * rcp(max(1e-5f, pathLen)));
	float3 tVals        = tStart + float3(0.15f, 0.50f, 0.85f) * pathLen;

	float3 distSq       = rPosSq + tVals * (rDotD2 + tVals);
	float3 h            = saturate((sqrt(distSq) - rInner) * invThickness);
	float3 density      = saturate(remappedCov * SGT_EvalLayerHeightDensity3(h)) * effPathRatio;
	float3 segTau       = density * (pathLen * float3(0.25f, 0.50f, 0.25f)) * _SGT_CloudDensity;

	float3 beer         = exp(-segTau);
	float3 beersLaw     = 1.0f - beer;
	float3 lumW         = lerp(beersLaw, beersLaw * 2.0f * (1.0f - beer * beer), powderWeight);
	float3 trans        = float3(1.0f, beer.x, beer.x * beer.y);
	float3 w            = beersLaw * trans;
	float  sumWeight    = dot(w, 1.0f);

	if (sumWeight <= 1e-5f)
		return float4(0.0f, _SGT_CloudsBrightness1.x, 1.0f, 0.5f * (tStart + tEnd));

	float3 br           = SGT_EvalLayerBrightness3(h);
	float  sumPowder    = dot(lumW, trans);
	float  invSumWeight = rcp(sumWeight);
	float  rawAlpha     = 1.0f - (beer.x * beer.y * beer.z);
	float  effBright    = sumPowder > 1e-5f ? dot(br * lumW, trans) * rcp(sumPowder) : _SGT_CloudsBrightness1.x;

	return float4(rawAlpha, effBright, sumPowder * invSumWeight, dot(tVals, w) * invSumWeight);
}

void SGT_GetShellCloud(float3 worldCamPos, float3 wdir, float wfar, float3 sunDir, float dither, float4 lighting, out float4 shellCloudColor, out float shellCloudDepth)
{
	shellCloudColor = 0.0f;
	shellCloudDepth = 0.0f;

	if (_SGT_CloudDensity <= 0.0f) return;

	float3 rayPos       = mul(_SGT_WorldToCloud, float4(worldCamPos, 1.0f)).xyz;
	float3 cloudDirVec  = mul(_SGT_WorldToCloud, float4(wdir, 0.0f)).xyz;
	float  worldToCloud = length(cloudDirVec);
	float3 rayDir       = cloudDirVec * rcp(max(1e-18f, worldToCloud));

	float  rInner       = _SGT_CloudSize.z > 0.0f
	                    ? saturate(_SGT_CloudSize.w * rcp(_SGT_CloudSize.z))
	                    : saturate(_SGT_CloudRadius.z * rcp(max(_SGT_CloudRadius.w, 1e-6f)));
	float3 outerHit     = SGT_SphereTest(rayPos, rayDir, 1.0f);
	if (outerHit.z <= 0.0f || outerHit.y <= 0.0f) return;

	float3 innerHit     = SGT_SphereTest(rayPos, rayDir, rInner);
	float  tStart       = max(0.0f, outerHit.x);
	float  tEnd         = min(wfar * worldToCloud, (innerHit.z > 0.0f && innerHit.x > 0.0f) ? min(outerHit.y, innerHit.x) : 0.5f * (outerHit.x + outerHit.y));

	#if _SGT_CROSSSECTION_HALF || _SGT_CROSSSECTION_WEDGE || _SGT_CROSSSECTION_CHUNK
		float3 ocam        = mul(_SGT_WorldToSky, float4(worldCamPos, 1.0f)).xyz;
		float3 skyDirVec   = mul(_SGT_WorldToSky, float4(wdir, 0.0f)).xyz;
		float  skyScale    = length(skyDirVec);
		float3 odir        = skyDirVec * rcp(max(1e-18f, skyScale));
		float  skyToCloud  = worldToCloud * rcp(max(1e-18f, skyScale));
		float  tCutStart   = -1e20f;
		float  tCutEnd     =  1e20f;
		float4 planes[3]   = { _SGT_CrossSectionPlane1, _SGT_CrossSectionPlane2, _SGT_CrossSectionPlane3 };
		#if _SGT_CROSSSECTION_HALF
			int planeCount = 1;
		#elif _SGT_CROSSSECTION_WEDGE
			int planeCount = 2;
		#else
			int planeCount = 3;
		#endif

		for (int i = 0; i < planeCount; i++)
		{
			float tMin, tMax;
			SGT_GetPlaneVoidInterval(ocam, odir, planes[i], tMin, tMax);
			tCutStart = max(tCutStart, tMin);
			tCutEnd   = min(tCutEnd,   tMax);
		}

		if (tCutStart < tCutEnd && tCutEnd > 0.0f)
		{
			tCutStart = max(0.0f, tCutStart) * skyToCloud;
			tCutEnd   = tCutEnd * skyToCloud;

			if (tCutStart <= tStart && tCutEnd >= tEnd)       tStart = tEnd;
			else if (tCutStart <= tStart && tCutEnd > tStart) tStart = min(tEnd, tCutEnd);
			else if (tCutStart < tEnd && tCutEnd >= tEnd)     tEnd   = max(tStart, tCutStart);
			else if (tCutStart > tStart && tCutEnd < tEnd)    tEnd   = tCutStart;
		}
	#endif

	float  pathLen      = tEnd - tStart;
	if (pathLen <= 0.0f) return;

	float3 midPos       = rayPos + rayDir * (0.5f * (tStart + tEnd));
	float4 cov          = tex2Dlod(_SGT_CloudCoverageTex, float4(SGT_DirectionToEquirectangular(midPos), 0.0f, 0.0f));
	float  remappedCov  = saturate((dot(_SGT_CloudsSampleChannels[0], cov) - _SGT_CloudsSamples0.x) * _SGT_CloudsSamples1.x);
	if (remappedCov <= 1e-4f || remappedCov * _SGT_CloudsDensities.x * pathLen * _SGT_CloudDensity <= 0.0513f) return;

	#if _SGT_LIGHTING
		float3 cloudLightDir = normalize(mul(_SGT_WorldToCloud, float4(_SGT_LightDirection[0].xyz, 0.0f)).xyz);
	#else
		float3 cloudLightDir = normalize(midPos);
	#endif

	float  powderWeight = (0.5f + 0.5f * dot(rayDir, cloudLightDir)) * _SGT_CloudShadowData.w;
	float  outerRadius  = _SGT_CloudSize.z > 0.0f ? _SGT_CloudSize.z : max(1e-6f, _SGT_CloudRadius.w);
	float  stepLen      = _SGT_CloudDetail.x > 0.0f ? (_SGT_CloudDetail.x * rcp(outerRadius)) : (max(1e-4f, 1.0f - rInner) * 0.2f);
	float4 colInt       = SGT_IntegrateShellColumn(remappedCov, dot(rayPos, rayPos), 2.0f * dot(rayPos, rayDir), tStart, tEnd, rInner, stepLen, powderWeight);
	if (colInt.x <= 0.05f) return;

	float3 baseColor    = lerp(_SGT_CloudColor.xyz, _SGT_CloudColor2.xyz, saturate(dot(cov, 1.0f))) * colInt.y;
	float4 color        = saturate((float4(baseColor * colInt.x * colInt.z, colInt.x) - 0.05f) * (1.0f / 0.9f));
	if (color.a <= 0.0001f) return;

	float3 worldHit     = mul(_SGT_CloudToWorld, float4(rayPos + rayDir * colInt.w, 1.0f)).xyz;
	float3 skyHit       = mul(_SGT_WorldToSky, float4(worldHit, 1.0f)).xyz;
	float3 scatterFact  = color.a * (1.0f - color.a) * _SGT_CloudScatteringColor.rgb;
	SGT_PhaseParams p   = SGT_PreparePhaseParams(color.a);

	#if _SSS_HDRP
		float hdrpScale = 0.25f;
	#else
		float hdrpScale = 1.0f;
	#endif

	#if _SGT_LIGHTING
		float3 lightSum   = 0.0f;
		float3 scattering = 0.0f;

		for (int j = 0; j < _SGT_LightCount; j++)
		{
			lightSum   += _SGT_LightColor[j].xyz;
			scattering += _SGT_LightColor[j].xyz * SGT_EvalShellScattering(dot(-wdir, _SGT_LightDirection[j].xyz), p);
		}

		color.rgb = color.rgb * lightSum * hdrpScale + scattering * scatterFact;
	#else
		float3 lightSum    = 1.0f;
		float3 worldSunDir = normalize(mul(_SGT_SkyToWorld, float4(sunDir, 0.0f)).xyz);
		float3 scattering  = SGT_EvalShellScattering(dot(-wdir, worldSunDir), p);

		color.rgb = (color.rgb + scattering * scatterFact) * hdrpScale;
	#endif

	float3 ambient      = _SGT_AmbientColor.xyz * _SGT_CloudAmbientTint.xyz * hdrpScale;
	float4 skyColor     = SGT_SimpleAtmosphere(worldCamPos, worldHit, 1.0f, 1.0f);
	color.rgb          *= SGT_AtmosphereColor(skyHit, sunDir, dither) + ambient;
	color.rgb           = lerp(color.rgb, skyColor.xyz * lightSum * color.a, skyColor.w);

	shellCloudColor     = color;
	shellCloudDepth     = distance(worldHit, worldCamPos);
}

#endif