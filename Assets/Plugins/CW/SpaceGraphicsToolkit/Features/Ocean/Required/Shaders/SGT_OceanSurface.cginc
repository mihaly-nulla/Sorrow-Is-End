BEGIN_OPTIONS
END_OPTIONS

BEGIN_PROPERTIES
	[HideInInspector] _SGT_SurfaceColor("", Color) = (0,0,0)
	[HideInInspector] _SGT_SurfaceDensity("", Float) = 0
	[HideInInspector] _SGT_SurfaceMinimumOpacity("", Float) = 0
	[HideInInspector] _SGT_SurfaceSmoothness("", Float) = 0

	[HideInInspector] _SGT_UnderwaterColor("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_UnderwaterDensity("", Float) = 0
	[HideInInspector] _SGT_UnderwaterMinimumOpacity("", Float) = 0
	[HideInInspector] _SGT_UnderwaterBrightness("", Float) = 0
	[HideInInspector] _SGT_UnderwaterShadowRange("", Float) = 0

	[Header(REFRACTION)]
	[Toggle(_SGT_REFRACTION)] _SGT_Refraction("	Enable", Float) = 0
	_SGT_RefractionDistance("	Distance", Float) = 1

	[Header(LIGHTING)]
	[Toggle(_SGT_LIGHTING)] _SGT_Lighting("	Enable", Float) = 0

	[Header(SOLID CORE)]
	[Toggle(_SGT_SOLID_CORE)] _SGT_SolidCore("	Enable", Float) = 0

	[Header(CLOUDS)]
	[Toggle(_SGT_CLOUDS)] _SGT_Clouds("	Enable", Float) = 0
	[HideInInspector] [NoScaleOffset] _SGT_CloudShadowTex("", 2D) = "black" {}
	[HideInInspector] _SGT_CloudShadowDirection("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_CloudShadowOpacity("", Vector) = (0,0,0,0)

	[Header(CAUSTICS)]
	[Toggle(_SGT_CAUSTICS)] _SGT_Caustics("	Enable", Float) = 0
	[NoScaleOffset] _SGT_CausticsTexure("	Texture (R)", 3D) = "black" {}
	_SGT_CausticsTopSharpness("	Top Sharpness", Float) = 1
	_SGT_CausticsSpeed("	Speed", Float) = 0.2
	_SGT_CausticsBrightness("	Brightness", Float) = 10.0

	[Header(SHORE)]
	[Toggle(_SGT_SHORE)] _SGT_Shore("	Enable", Float) = 0
	[NoScaleOffset] _SGT_ShoreTex("	Texture (RGB)", 2D) = "black" {}
	_SGT_ShoreColor("	Color", Color) = (1,1,1)
	_SGT_ShoreDistance("	Distance", Float) = 50
	_SGT_ShoreWidth("	Width", Range(0.1, 10)) = 1
	_SGT_ShoreBias("	Bias", Range(0, 1)) = 0.5
	_SGT_ShoreScale("	Scale", Range(0.1, 10)) = 3.2
	_SGT_ShoreThreshold("	Threshold", Range(0.05, 0.95)) = 0.42
	_SGT_ShoreSharpness("	Sharpness", Range(0.02, 0.5)) = 0.18
	_SGT_ShoreOpacity("	Opacity", Range(0, 1)) = 0.85

	[Header(FOAM)]
	[Toggle(_SGT_FOAM)] _SGT_Foam("	Enable", Float) = 1
	_SGT_FoamDistance("	Distance", Float) = 2000
	_SGT_FoamScale("	Scale", Range(0.05, 5)) = 0.6
	_SGT_FoamMin("	Min", Range(0.0, 1.0)) = 0.25
	_SGT_FoamMax("	Max", Range(0.0, 1.0)) = 0.75
	_SGT_FoamSharpness("	Sharpness", Range(0.02, 0.5)) = 0.22
	_SGT_FoamOpacity("	Opacity", Range(0, 1)) = 0.9

	[Header(FAST REFLECTIONS)]
	[KeywordEnum(Off, Clouds, Scene, Filled)] _SGT_FastSSR("	", Float) = 0
	_SGT_FssrRange("	Hole Fill Range", Float) = 0.5

	[Header(SUBSURFACE SCATTERING)]
	[Toggle(_SGT_FASTSSS)] _SGT_SSS("	Enable", Float) = 0
END_PROPERTIES

BEGIN_CBUFFER
END_CBUFFER

BEGIN_DEFINES
	#pragma shader_feature_local _SGT_REFRACTION_OFF _SGT_REFRACTION
	#pragma shader_feature_local _SGT_LIGHTING_OFF _SGT_LIGHTING
	#pragma shader_feature_local _SGT_SOLID_CORE_OFF _SGT_SOLID_CORE
	#pragma shader_feature_local _SGT_CLOUDS_OFF _SGT_CLOUDS
	#pragma shader_feature_local _SGT_CAUSTICS_OFF _SGT_CAUSTICS
	#pragma shader_feature_local _SGT_SHORE_OFF _SGT_SHORE
	#pragma shader_feature_local _SGT_FOAM_OFF _SGT_FOAM
	#pragma shader_feature_local _SGT_FASTSSR_OFF _SGT_FASTSSR_CLOUDS _SGT_FASTSSR_SCENE _SGT_FASTSSR_FILLED
	#pragma shader_feature_local _SGT_FASTSSS_OFF _SGT_FASTSSS
	#pragma multi_compile __ CW_COMPRESS_POSITIONS
END_DEFINES

#pragma instancing_options procedural:SetupOceanInstancing
#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

float _SGT_RefractionDistance;
float _SGT_OceanUnderwaterDistance;

float  _SGT_OceanContrast;
float  _SGT_OceanSaturation;
float4 _SGT_OceanSurfaceColor;
float4 _SGT_OceanSurfaceScattering;
float  _SGT_OceanSurfaceDensity;
float  _SGT_OceanSurfaceSmoothness;

sampler3D _SGT_CausticsTexure;
float     _SGT_CausticsTopSharpness;
float     _SGT_CausticsSpeed;
float     _SGT_CausticsBrightness;

sampler2D _SGT_CloudShadowTex;
float3    _SGT_CloudShadowDirection;
float4    _SGT_CloudShadowOpacity;
float4x4  _SGT_CloudShadowMatrix;

sampler2D _SGT_ShoreTex;
float4    _SGT_ShoreColor;
float     _SGT_ShoreDistance;
float     _SGT_ShoreWidth;
float     _SGT_ShoreBias;
float     _SGT_ShoreScale;
float     _SGT_ShoreThreshold;
float     _SGT_ShoreSharpness;
float     _SGT_ShoreOpacity;

float _SGT_FoamDistance;
float _SGT_FoamScale;
float _SGT_FoamMin;
float _SGT_FoamMax;
float _SGT_FoamSharpness;
float _SGT_FoamOpacity;

float _SGT_FssrRange;

static const float2 SGT_OceanFssrSpiral[8] =
{
	float2(-0.26079585,  0.23862939), float2( 0.04372821, -0.49808417),
	float2( 0.34014796,  0.50921445), float2(-0.67740998, -0.20277012),
	float2( 0.67307898, -0.41468624), float2(-0.22078074,  0.83741022),
	float2(-0.46487236, -0.80398613), float2( 0.94695046,  0.32137955)
};

float4x4 _SGT_ObjectToWorld;
float4x4 _SGT_WorldToObject;

void SetupOceanInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = _SGT_ObjectToWorld;
		unity_WorldToObject = _SGT_WorldToObject;
	#endif
}

float3 SGT_GradeOceanColor(float3 col, float weight)
{
	float luma = dot(col, float3(0.2126, 0.7152, 0.0722));
	if (luma > 1e-5)
	{
		float pivot   = 0.18;
		float logLuma = log2(luma / pivot);
		float newLuma = pivot * exp2(logLuma * lerp(1.0, _SGT_OceanContrast, weight));
		col          *= newLuma / luma;
	}

	float gradedLuma = dot(col, float3(0.2126, 0.7152, 0.0722));
	float sat        = lerp(1.0, _SGT_OceanSaturation, weight);
	return max(0.0, lerp(gradedLuma.xxx, col, sat));
}

float SGT_OceanGrazingFactor(float3 viewDir, float3 normal, float surfaceDist)
{
	float ndotv         = saturate(dot(-viewDir, normal));
	float grazingFactor = pow(1.0 - ndotv, 2.2);
	float distFactor    = 1.0 - exp(-surfaceDist * 0.012);
	return saturate(grazingFactor * 0.65 + distFactor * 0.35);
}

float SGT_OceanTroughAO(float waveHeight, float2 waveScale)
{
	float normalizedHeight = clamp(waveHeight * waveScale.x, -1.0, 1.0);
	float minAO            = saturate(0.28 / max(_SGT_OceanContrast, 0.25));
	float rawAO            = lerp(minAO, 1.0, smoothstep(-0.95, 0.35, normalizedHeight));
	return lerp(1.0, rawAO, waveScale.y);
}

float SGT_OceanReconstructWorldDist(float2 screenUV)
{
	float dist = SSS_GetSceneWorldDistance(screenUV, SSS_GetSceneDepth(screenUV));
	#if CW_COMPRESS_POSITIONS
		dist = SSS_DecompressWorldDist(dist);
	#endif
	return clamp(dist, 0, 50000000);
}

float3 SGT_OceanReconstructWorldPos(float2 screenUV)
{
	float3 pos = SSS_GetSceneWorldPosition(screenUV, SSS_GetSceneDepth(screenUV));
	#if CW_COMPRESS_POSITIONS
		pos = SSS_DecompressWorld(pos);
	#endif
	return pos;
}

float SGT_OceanSampleCloudDensity(float3 wpos, float bias)
{
	float3 cpos = mul(_SGT_CloudShadowMatrix, float4(wpos, 1.0)).xyz;
	float3 chit = SGT_SphereTest(cpos, _SGT_CloudShadowDirection, 1.0);
	float2 uv   = SGT_DirectionToEquirectangular(normalize(cpos + chit.y * _SGT_CloudShadowDirection));
	return saturate(dot(tex2Dbias(_SGT_CloudShadowTex, float4(uv, 0.0, bias)), _SGT_CloudShadowOpacity));
}

float2 SGT_OceanProjectWorldToScreen(float3 worldPos)
{
	float4 cs = mul(UNITY_MATRIX_VP, float4(SSS_AbsoluteToWorld(worldPos), 1.0));
	cs.y *= _ProjectionParams.x;
	return (cs.xy / cs.w) * 0.5 + 0.5;
}

float SGT_OceanSurfacePlaneDelta(float3 worldPos)
{
	return dot(_SGT_OceanPlaneData.xyz, worldPos) + _SGT_OceanPlaneData.w;
}

float SGT_OceanSampleCaustics(float3 worldPosition, float3 worldEyeNormal, float dist, float waveOffset, bool underwater)
{
	float slice   = _Time.y * _SGT_CausticsSpeed;
	float delta   = SGT_OceanSurfacePlaneDelta(worldPosition) - waveOffset;
	float shore   = underwater ? 1.0 : saturate(-delta * _SGT_CausticsTopSharpness);
	float deep    = exp(min(0.0, delta) * _SGT_OceanSurfaceDensity);
	float invDeep = 1.0 - deep;
	float slope   = saturate(dot(worldEyeNormal, _SGT_OceanCausticsDirection));
	float lod     = invDeep * 2.5 + (1.0 - exp(-dist * _SGT_OceanSurfaceDensity * 0.1)) * 3.5;

	worldPosition += tex3D(_SGT_OceanNoiseTex, worldPosition * 0.1 + float3(0, 0, _Time.x)).x * invDeep * invDeep * 0.5;

	float2 posA      = mul(_SGT_OceanCausticsMatrixA, float4(worldPosition, 1.0)).xy;
	float2 posB      = mul(_SGT_OceanCausticsMatrixB, float4(worldPosition, 1.0)).xy;
	float  causticsA = tex3Dlod(_SGT_CausticsTexure, float4(posA, slice, lod)).x;
	float  causticsB = tex3Dlod(_SGT_CausticsTexure, float4(posB, slice, lod)).x;
	float  caustics  = pow(saturate(lerp(causticsA, causticsB, _SGT_OceanCausticsBlend)), 1.6);

	return caustics * shore * deep * slope * _SGT_CausticsBrightness * 1.75;
}

float2 SGT_OceanFixRefractedUV(float2 originalUV, float2 refractedUV)
{
	float2 uvOffset         = refractedUV - originalUV;
	float2 relevantEdgeDist = lerp(1.0 - originalUV, originalUV, step(uvOffset, 0.0));
	float2 attenuation      = saturate(relevantEdgeDist / (abs(uvOffset) + 0.25));
	return lerp(originalUV, refractedUV, min(attenuation.x, attenuation.y));
}

float SGT_OceanDirectionalEdgeFade(float2 screenUV, float2 reflectedUV)
{
	float2 normDir  = normalize(reflectedUV - screenUV + 1e-6);
	float2 edgeDist = saturate(lerp(reflectedUV, 1.0 - reflectedUV, step(0, normDir)) * 10.0);
	float2 fade2    = lerp(1.0, edgeDist, abs(normDir));
	return fade2.x * fade2.y;
}

float2 SGT_OceanSnapUV(float2 screenUV)
{
	return (floor(screenUV * _ScreenParams.xy) + 0.5) / _ScreenParams.xy;
}

float2 SGT_OceanClampScreenUV(float2 uv)
{
	float2 halfTexel = 0.5 / _ScreenParams.xy;
	return clamp(uv, halfTexel, 1.0 - halfTexel);
}

float SGT_OceanRayAlign(float3 origin, float3 dir, float3 target, float lo, float hi)
{
	return smoothstep(lo, hi, dot(dir, normalize(target - origin)));
}

float3 SGT_OceanSurfaceSSR(float2 screenUV, float3 worldPos, float3 worldNormal, float3 worldViewDir, float surfaceDistance, float wmax, float3 baseColor, float3 lighting)
{
	float3 planetUp     = normalize(worldPos - _SGT_OceanSphereData.xyz);
	float3 reflectedDir = reflect(worldViewDir, worldNormal);
	reflectedDir        = normalize(reflectedDir + planetUp * 0.14);

	float  skyThickness = (_SGT_SkyRadius.y - _SGT_SkyRadius.x) * 0.5;
	float  tap1Depth    = SGT_OceanReconstructWorldDist(SGT_OceanClampScreenUV(SGT_OceanProjectWorldToScreen(worldPos + reflectedDir * skyThickness)));
	float  travelDist   = (tap1Depth > surfaceDistance && tap1Depth < wmax) ? max(1.0, tap1Depth - surfaceDistance) : skyThickness;

	float3 reflectedPos   = worldPos + reflectedDir * travelDist;
	float2 rawReflectedUV = SGT_OceanProjectWorldToScreen(reflectedPos);
	float2 reflectedUV    = SGT_OceanClampScreenUV(rawReflectedUV);
	float  reflectedDepth = SGT_OceanReconstructWorldDist(reflectedUV);
	float3 reflectedVDir  = normalize(reflectedPos - _WorldSpaceCameraPos);

	#if _SGT_CLOUDS
		float4 cloudColor;
		float  cloudDepth;
		CW_SampleVolumetricsDefault(reflectedUV, reflectedVDir, cloudColor, cloudDepth);
		if (cloudColor.w > 0.0)
		{
			#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
				cloudColor.xyz *= GetCurrentExposureMultiplier();
			#endif
			float fadeC = SGT_OceanDirectionalEdgeFade(screenUV, rawReflectedUV) * SGT_OceanRayAlign(worldPos, reflectedDir, _WorldSpaceCameraPos + reflectedVDir * cloudDepth, 0.95, 0.99) * step(surfaceDistance, cloudDepth);
			baseColor   = lerp(baseColor, 0.0, cloudColor.w * fadeC) + cloudColor.xyz * fadeC;
		}
	#endif

	float3 reflectedColor = baseColor;
	float  hitValid       = (reflectedDepth > surfaceDistance && reflectedDepth < wmax) ? SGT_OceanRayAlign(worldPos, reflectedDir, _WorldSpaceCameraPos + reflectedVDir * reflectedDepth, 0.85, 0.98) : 0.0;

	#if _SGT_FASTSSR_SCENE || _SGT_FASTSSR_FILLED
		if (hitValid > 0.0) reflectedColor = SSS_GetSceneColorHD(SGT_OceanSnapUV(reflectedUV));
	#endif

	#if _SGT_FASTSSR_FILLED
		if (hitValid < 0.5)
		{
			float  angle  = 0.0;
			float2 aspect = float2(_ScreenParams.y / _ScreenParams.x, 1.0);
			[unroll]
			for (int i = 1; i <= 8; i++)
			{
				angle += 2.39996323;
				float2 uv = SGT_OceanClampScreenUV(reflectedUV + float2(cos(angle), sin(angle)) * aspect * (0.005 * _SGT_FssrRange * sqrt(i / 8.0)));
				float  d2 = SGT_OceanReconstructWorldDist(uv);
				float  v2 = (d2 > surfaceDistance && d2 < wmax) ? SGT_OceanRayAlign(worldPos, reflectedDir, _WorldSpaceCameraPos + reflectedVDir * d2, 0.97, 0.998) : 0.0;
				if (v2 > hitValid)
				{
					reflectedColor = SSS_GetSceneColorHD(SGT_OceanSnapUV(uv));
					reflectedDepth = d2;
					hitValid       = v2;
					if (hitValid > 0.9) break;
				}
			}
		}
	#endif

	float4 refFog  = SGT_SimpleAtmosphere(worldPos, _WorldSpaceCameraPos + reflectedVDir * reflectedDepth, 1.0, 1.0);
	reflectedColor = lerp(reflectedColor, refFog.xyz * lighting, refFog.w * 0.35);
	
	return lerp(baseColor, reflectedColor, SGT_OceanDirectionalEdgeFade(screenUV, rawReflectedUV) * hitValid);
}

float3 SGT_OceanUnderwaterSSR(float3 worldPos, float3 worldNormal, float3 worldViewDir, float worldEyeDepth, float surfaceDistance, float3 baseColor, float wmax)
{
	worldEyeDepth = min(worldEyeDepth, distance(_WorldSpaceCameraPos, _SGT_OceanSphereData.xyz));

	float3 reflectedPos = worldPos + reflect(worldViewDir, worldNormal) * abs(worldEyeDepth - surfaceDistance);
	float2 uv           = SGT_OceanProjectWorldToScreen(reflectedPos);
	float2 edge         = saturate(1.0 - abs(uv * 2.0 - 1.0));

	if (SGT_OceanReconstructWorldDist(uv) < wmax) baseColor = SSS_GetSceneColorHD(uv);
	return baseColor * edge.x * edge.y;
}

float3 SGT_CalculateOceanSSS(float3 refractedDir, float3 lightDir, float3 lightColor, float waveHeight)
{
	float forwardDot = saturate(dot(refractedDir, lightDir));
	float f2         = forwardDot * forwardDot;
	float f4         = f2 * f2;
	float f8         = f4 * f4;
	float sunUp      = saturate(dot(lightDir, float3(0.0, 1.0, 0.0)));

	float3 forwardSSS = _SGT_OceanSurfaceScattering.xyz * _SGT_OceanSurfaceScattering.w * (f8 * f8) * lightColor * 81.0 * (1.0 - 1.0 / (1.0 + 5.0 * sunUp));
	float3 volumeSSS  = float3(0.00171, 0.05643, 0.09405) * lightColor * 1.59 * saturate(waveHeight * _SGT_OceanWaveInvAmplitude.x) * sunUp;
	return forwardSSS + volumeSSS;
}

void SGT_OceanApplyVolumetrics(inout float4 color, float2 screenUV, float3 viewDir, float wfar, float surfaceDistance, float3 sunDir, float dither, float3 lighting)
{
	float4 volCloudColor = 0.0, shellCloudColor = 0.0;
	float  volCloudDepth = 0.0, shellCloudDepth = 0.0;

	if (_SGT_HasVolumetricClouds > 0.0) CW_SampleVolumetrics(screenUV, viewDir, wfar, volCloudColor, volCloudDepth);
	if (_SGT_HasVolumetricClouds < 1.0) SGT_GetShellCloud(_WorldSpaceCameraPos, viewDir, wfar, sunDir, dither, float4(lighting, 0.0), shellCloudColor, shellCloudDepth);

	float4 cloudColor = lerp(shellCloudColor, volCloudColor, _SGT_HasVolumetricClouds);
	float  cloudDepth = volCloudColor.a > 0.0 ? volCloudDepth : shellCloudDepth;

	if (cloudColor.w > 0.001 && cloudDepth > 0.0 && (surfaceDistance == 0.0 || cloudDepth < abs(surfaceDistance)))
	{
		#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
			cloudColor.xyz *= GetCurrentExposureMultiplier();
		#endif
		color.rgb *= color.a;
		color.a   += cloudColor.a * (1.0 - color.a);
		color.rgb  = (cloudColor.rgb + color.rgb * (1.0 - cloudColor.a)) / max(color.a, 1e-6);
	}
}

void SGT_OceanBoostColor(inout float4 color, float3 rayPos, float rayMax, float rayFar, float3 lighting)
{
	float skyWeight = rayMax * 1.02 > rayFar;
	float luminance = dot(color.xyz, float3(0.2126, 0.7152, 0.0722));
	float boost     = dot(SGT_GetDensity2(rayPos, 1.0), 1) * lerp(1.0, luminance, _SGT_SkyRevealStars) * _SGT_SkyDepthOpaque;

	color.xyz *= lighting;
	color.w    = lerp(1.0, color.a, exp(-boost * skyWeight));
}

float SGT_OceanFresnel(float3 dir, float3 normal, float airIOR, float waterIOR, float power)
{
	float cosTheta = clamp(dot(dir, normal), 0.0, 1.0);
	float F0       = pow(abs((waterIOR / airIOR - 1.0) / (waterIOR / airIOR + 1.0)), 2.0);
	return F0 + (1.0 - F0) * pow(abs(1.0 - cosTheta), power);
}

float3 SGT_OceanGetSmoothedNormal(float3 worldEyePosition, float2 screenUV, float dither, float2 texelSize)
{
	float2 d  = lerp(2.0, 5.0, dither) * texelSize;
	float3 pR = SGT_OceanReconstructWorldPos(screenUV + float2(d.x, 0));
	float3 pU = SGT_OceanReconstructWorldPos(screenUV + float2(0, d.y));
	return normalize(cross(pR - worldEyePosition, pU - worldEyePosition));
}

void SSS_Vert(inout SSS_VertexData v)
{
	#if CW_COMPRESS_POSITIONS
		float3 wpos   = SSS_ObjectToWorld(v.position);
		v.extraV2F0.z = distance(_WorldSpaceCameraPos, wpos);
		v.position    = SSS_WorldToObject(SSS_CompressWorld(wpos));
	#endif
}
void SSS_Frag(inout SSS_SurfaceData s, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = _WorldSpaceCameraPos - d.worldSpaceViewDir * d.extraV2F0.z;
	#endif

	float  airIOR           = 1.0;
	float  waterIOR         = 1.33;
	float3 wdir             = -d.worldSpaceViewDir;
	float  dither           = SGT_DitherFast(d.screenUV);
	float  worldEyeDepth    = SGT_OceanReconstructWorldDist(d.screenUV);
	float3 worldEyePosition = _WorldSpaceCameraPos + wdir * worldEyeDepth;
	float  wmax             = distance(_WorldSpaceCameraPos, d.worldSpacePosition);
	float  wfar             = min(wmax, worldEyeDepth);

	float  surfaceDistance;
	float3 surfaceNormal;
	float  waveFoam;
	bool   useCavityNormal;
	SGT_GetOceanData(d.screenUV, surfaceDistance, surfaceNormal, waveFoam, useCavityNormal);

	if (useCavityNormal && surfaceDistance != 0.0)
	{
		float3 hitPos = _WorldSpaceCameraPos + wdir * abs(surfaceDistance);
		float3 dPdx   = ddx(hitPos);
		float3 dPdy   = ddy(hitPos);
		float3 crossN = cross(dPdy, dPdx);

		if (dot(crossN, crossN) > 1e-12)
		{
			surfaceNormal  = normalize(crossN);
			surfaceNormal *= sign(dot(surfaceNormal, -wdir));
		}
	}

	surfaceDistance = max(surfaceDistance, -10000);
	if (surfaceDistance > 0.0) wfar = min(wfar, abs(surfaceDistance));

	float3 ocam = mul(_SGT_WorldToSky, float4(_WorldSpaceCameraPos, 1.0)).xyz;
	float3 ofar = mul(_SGT_WorldToSky, float4(_WorldSpaceCameraPos + wdir * wfar, 1.0)).xyz;
	float  omax = distance(ocam, ofar);
	float3 odir = normalize(mul(_SGT_WorldToSky, float4(wdir, 0.0)).xyz);
	float3 odst = SGT_SphereTest(ocam, odir, 1.0);

	if (odst.z < 0.0) discard;

	if (surfaceDistance > 0.0 && (length(ofar) > 1.0 || omax < odst.x))
	{
		surfaceDistance = 0.0;
		useCavityNormal = false;
	}

	float3 worldHit   = _WorldSpaceCameraPos + wdir * abs(surfaceDistance);
	float  waveHeight = SGT_OceanSurfacePlaneDelta(worldHit);

	odst.xy = max(odst.xy, 0.0);

	#if _SGT_SOLID_CORE
		float3 ihit = SGT_SphereTest(ocam, odir, _SGT_SkyRadius.w);
		omax = ihit.z > 0.0 && ihit.x > 0.0 ? min(ihit.x, omax) : omax;
	#endif

	float3 rayPos = ocam + odir * odst.x;
	float3 rayDir = odir;
	float  rayFar = SGT_SphereTest(rayPos, rayDir, 1.0).y;
	float  rayMax = min(odst.y, omax) - odst.x;

	#if _SGT_LIGHTING
		float3 sunDir   = normalize(mul(_SGT_WorldToSky, float4(_SGT_LightDirection[0].xyz, 0.0)).xyz);
		float3 lighting = 0.0;
		for (int i = 0; i < _SGT_LightCount; i++) lighting += _SGT_LightColor[i].xyz;
	#else
		float3 sunDir   = normalize(rayPos);
		float3 lighting = 1.0;
	#endif

	#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
		lighting *= GetCurrentExposureMultiplier();
	#endif

	float3 oceanTransmittance, oceanScatter;
	float  fresnelPower = lerp(5.0, 7.5, saturate((_SGT_OceanContrast - 1.0) * 0.5));

	if (surfaceDistance < 0.0)
	{
		d.worldSpacePosition = worldHit;
		d.worldSpaceNormal   = surfaceNormal;
		d.worldSpaceTangent  = normalize(cross(float3(0, 1, 0), d.worldSpaceNormal));
		s.Smoothness         = _SGT_OceanSurfaceSmoothness;
		s.Alpha              = 1.0;

		float3 refractDir         = refract(wdir, d.worldSpaceNormal, waterIOR / airIOR);
		float  dist               = min(-surfaceDistance, worldEyeDepth);
		float2 worldCamUnderwater = max(0.0, -float2(SGT_OceanSurfacePlaneDelta(_WorldSpaceCameraPos), SGT_OceanSurfacePlaneDelta(_WorldSpaceCameraPos + wdir * _SGT_OceanUnderwaterDistance * (0.75 + 0.25 * dither))));
		float3 colorWithoutClouds = SGT_UnderwaterAtmosphere(rayPos, rayDir, sunDir, _SGT_SkyExposure, dither);

		SGT_GetOceanTransmittanceScatter(oceanTransmittance, oceanScatter, dist, wdir, _SGT_LightDirection[0].xyz, lighting, colorWithoutClouds, worldCamUnderwater, _SGT_OceanSurfaceColor.xyz, _SGT_OceanSurfaceDensity);
		oceanScatter = SGT_GradeOceanColor(oceanScatter, 1.0);

		if (abs(surfaceDistance) < worldEyeDepth)
		{
			s.Albedo        = 0.0;
			d.extraV2F1.xyz = 0.0;

			#if _SGT_REFRACTION
				#if _SGT_FASTSSR
					d.extraV2F1.xyz += SGT_OceanUnderwaterSSR(d.worldSpacePosition, surfaceNormal, wdir, -worldEyeDepth, surfaceDistance, _SGT_OceanSurfaceColor.xyz, wmax) * SGT_OceanFresnel(wdir, d.worldSpaceNormal, waterIOR, airIOR, fresnelPower);
				#endif

				if (length(refractDir) > 0.0)
				{
					rayDir       = normalize(mul(_SGT_WorldToSky, float4(-normalize(refractDir), 0.0)).xyz);
					float4 color = SGT_Atmosphere(rayPos, rayDir, rayFar, rayFar, sunDir, _SGT_SkyExposure, dither, 1.0, 1.0);
					SGT_OceanBoostColor(color, rayPos, rayFar, rayFar, lighting);
					d.extraV2F1.xyz += SGT_GradeSkyColor(color.xyz);
				}
			#endif

			d.extraV2F0.xyz = oceanTransmittance;
			d.extraV2F1.xyz = d.extraV2F1.xyz * oceanTransmittance + oceanScatter;
		}
		else
		{
			d.extraV2F0.xyz = 0.0;
			d.extraV2F1.xyz = SSS_GetSceneColorHD(d.screenUV);

			#if _SGT_CAUSTICS
				d.extraV2F1.xyz *= 1.0 + SGT_OceanSampleCaustics(worldEyePosition, SGT_OceanGetSmoothedNormal(worldEyePosition, d.screenUV, dither, 0.005), dist, 0.0, true);
			#endif

			d.extraV2F1.xyz = d.extraV2F1.xyz * oceanTransmittance + oceanScatter;
		}
	}
	else if (surfaceDistance > 0.0 && surfaceDistance < worldEyeDepth)
	{
		d.worldSpacePosition = worldHit;
		d.worldSpaceNormal   = surfaceNormal;
		d.worldSpaceTangent  = normalize(cross(float3(0, 1, 0), d.worldSpaceNormal));

		float3 refractDir         = normalize(refract(wdir, d.worldSpaceNormal, airIOR / waterIOR));
		float4 color              = SGT_Atmosphere(rayPos, rayDir, rayFar, rayMax, sunDir, _SGT_SkyExposure, dither, 1.0, 1.0);
		SGT_OceanBoostColor(color, rayPos, rayMax, rayFar, lighting);
		float3 colorWithoutClouds = color.xyz;
		SGT_OceanApplyVolumetrics(color, d.screenUV, wdir, wfar, surfaceDistance, sunDir, dither, lighting);

		#if _SGT_REFRACTION
			float2 refractedUV     = SGT_OceanFixRefractedUV(d.screenUV, SGT_OceanProjectWorldToScreen(d.worldSpacePosition + refractDir * _SGT_RefractionDistance));
			float3 refractedPos    = SGT_OceanReconstructWorldPos(refractedUV);
			float  refractedWeight = saturate(distance(_WorldSpaceCameraPos, refractedPos) - surfaceDistance);

			d.screenUV       = lerp(d.screenUV, refractedUV, refractedWeight);
			worldEyePosition = lerp(worldEyePosition, refractedPos, refractedWeight);
			worldEyeDepth    = refractedWeight > 0.0 ? SGT_OceanReconstructWorldDist(d.screenUV) : worldEyeDepth;
		#endif

		float dist     = max(0.0, worldEyeDepth - surfaceDistance);
		float troughAO = SGT_OceanTroughAO(waveHeight, _SGT_OceanWaveInvAmplitude);
		float grazing  = SGT_OceanGrazingFactor(wdir, d.worldSpaceNormal, surfaceDistance);

		float baseSmoothness = min(_SGT_OceanSurfaceSmoothness, 0.86);
		s.Smoothness         = lerp(baseSmoothness, 0.56, grazing);
		s.Alpha              = 1.0;

		SGT_GetOceanTransmittanceScatter(oceanTransmittance, oceanScatter, dist, wdir, _SGT_LightDirection[0].xyz, colorWithoutClouds, colorWithoutClouds, 0.0, _SGT_OceanSurfaceColor.xyz, _SGT_OceanSurfaceDensity);
		oceanScatter = SGT_GradeOceanColor(oceanScatter, 1.0) * troughAO;

		#if _SGT_REFRACTION
			s.Albedo            = 0.0;
			float3 seabedColor  = SSS_GetSceneColorHD(d.screenUV);
			float  shallowBoost = lerp(1.38, 1.0, saturate(dist * 0.35));
			seabedColor        *= shallowBoost;
			#if _SGT_CAUSTICS
				seabedColor += seabedColor * SGT_OceanSampleCaustics(worldEyePosition, SGT_OceanGetSmoothedNormal(worldEyePosition, d.screenUV, dither, 0.005), dist, waveHeight, false);
			#endif
			d.extraV2F1.xyz = seabedColor * oceanTransmittance + oceanScatter;
		#else
			s.Albedo = SGT_GradeOceanColor(_SGT_OceanSurfaceColor.xyz, 1.0) * troughAO;
		#endif

		#if _SGT_CLOUDS
			s.Albedo = lerp(s.Albedo, 0.0, SGT_OceanSampleCloudDensity(d.worldSpacePosition, 0.0));
		#endif

		#if _SGT_LIGHTING && _SGT_FASTSSS
			d.extraV2F1.xyz += SGT_GradeOceanColor(SGT_CalculateOceanSSS(refractDir, _SGT_LightDirection[0].xyz, colorWithoutClouds, waveHeight), 1.0) * _SGT_OceanFadeOpacity.x;
		#endif

		float3 planetUp      = normalize(worldHit - _SGT_OceanSphereData.xyz);
		float  slopeFacing   = pow(saturate(dot(d.worldSpaceNormal, planetUp)), 2.5);
		float  slopeContrast = pow(saturate(lerp(0.55, 1.15, slopeFacing)), _SGT_OceanContrast);
		float  fresnel       = SGT_OceanFresnel(-wdir, d.worldSpaceNormal, airIOR, waterIOR, fresnelPower);
		fresnel             *= saturate(dist * 0.35 + 0.18);

		#if _SGT_FASTSSR_OFF
			s.Occlusion     = troughAO;
			float3 opos     = mul(_SGT_WorldToSky, float4(d.worldSpacePosition, 1.0)).xyz;
			float3 onrm     = normalize(mul(_SGT_WorldToSky, float4(d.worldSpaceNormal, 0.0)).xyz);
			float3 oview    = normalize(mul(_SGT_WorldToSky, float4(d.worldSpaceViewDir, 0.0)).xyz);
			float3 reflDir  = reflect(-oview, onrm);
			reflDir         = normalize(reflDir + onrm * max(0.0, -dot(reflDir, onrm) + 0.02));
			float3 skyRefl  = SGT_SampleSkyReflection(opos, reflDir) * lerp(1.0, troughAO, 0.72) * slopeContrast;
			skyRefl        *= lerp(float3(1.0, 1.0, 1.0), float3(0.24, 0.45, 0.80), grazing);
			#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
				skyRefl *= GetCurrentExposureMultiplier();
			#endif
			skyRefl         = SGT_GradeOceanColor(skyRefl, 1.0);
			d.extraV2F1.xyz = lerp(d.extraV2F1.xyz + _SGT_AmbientColor.xyz * (0.02 * troughAO), skyRefl, fresnel);
		#else
			float3 reflectedColor = SGT_OceanSurfaceSSR(d.screenUV, d.worldSpacePosition, d.worldSpaceNormal, wdir, surfaceDistance, wmax, color.xyz, lighting);
			reflectedColor       *= lerp(1.0, troughAO, 0.72) * slopeContrast;
			float3 grazingTint    = normalize(max(_SGT_OceanSurfaceColor.xyz, 1e-4)) * 0.85;
			reflectedColor       *= lerp(float3(1.0, 1.0, 1.0), grazingTint, grazing);
			reflectedColor        = SGT_GradeOceanColor(reflectedColor, 1.0);
			d.extraV2F1.xyz       = lerp(d.extraV2F1.xyz + _SGT_AmbientColor.xyz * (0.02 * troughAO), reflectedColor, fresnel);
		#endif

		float shoreOnly   = 0.0;
		float innerCollar = 0.0;
		float midWeb      = 0.0;

		#if _SGT_SHORE
			float  stretch     = lerp(abs(dot(odir, _SGT_OceanPlaneData.xyz)), 1.0, _SGT_ShoreBias);
			float2 shorePosA   = mul(_SGT_OceanShoreMatrixA, float4(worldHit, 1.0)).xy * _SGT_ShoreScale;
			float2 shorePosB   = mul(_SGT_OceanShoreMatrixB, float4(worldHit, 1.0)).xy * _SGT_ShoreScale;
			float3 shoreTexA   = tex2D(_SGT_ShoreTex, shorePosA).xyz;
			float3 shoreTexB   = tex2D(_SGT_ShoreTex, shorePosB).xyz;
			float3 shoreTex    = lerp(shoreTexA, shoreTexB, _SGT_OceanShoreBlend);

			float  waveModA    = tex2D(_SGT_ShoreTex, shorePosA * 0.25).g;
			float  waveModB    = tex2D(_SGT_ShoreTex, shorePosB * 0.25).g;
			float  waveMod     = lerp(waveModA, waveModB, _SGT_OceanShoreBlend);

			float  shoreDepth  = max(0.0, dist - waveHeight * 0.35) * stretch * _SGT_ShoreWidth * lerp(0.75, 1.45, waveMod);
			float  shoreFade   = 1.0 - saturate(surfaceDistance / _SGT_ShoreDistance);
			float  contact     = 1.0 - exp(-dist * 600.0);
			float3 shoreEnv    = exp(-shoreDepth * float3(9.5, 4.2, 1.8)) * shoreFade * contact;

			float  tOuter      = saturate(_SGT_ShoreThreshold + 0.12);
			float  tMid        = _SGT_ShoreThreshold;
			float  tInner      = max(0.02, _SGT_ShoreThreshold - 0.14);

			float  outerWeb    = smoothstep(tOuter, min(1.0, tOuter + _SGT_ShoreSharpness), shoreTex.b * shoreEnv.z);
			midWeb             = smoothstep(tMid,   min(1.0, tMid   + _SGT_ShoreSharpness), shoreTex.g * shoreEnv.y);
			innerCollar        = smoothstep(tInner, min(1.0, tInner + _SGT_ShoreSharpness), max(shoreTex.r, shoreTex.g * 0.85) * shoreEnv.x);
			shoreOnly          = saturate(max(outerWeb * 0.75, max(midWeb * 0.90, innerCollar))) * _SGT_ShoreOpacity;
		#endif

		float fftFoam = 0.0;
		float fftCore = 0.0;

		#if _SGT_FOAM
			float  foamDistRatio = saturate(surfaceDistance / max(_SGT_FoamDistance, 1.0));
			float  crestFade     = 1.0 - smoothstep(0.5, 1.0, foamDistRatio);

			float  ndotv         = saturate(dot(-wdir, d.worldSpaceNormal));
			float  grazingAngle  = 1.0 - ndotv;
			float  grazingFactor = pow(grazingAngle, 5.0);

			float  wavePresence  = saturate(_SGT_OceanWaveInvAmplitude.y);
			float  ampFactor     = 1.0 - pow(1.0 - wavePresence, 3.0);

			float  foamAmount    = lerp(_SGT_FoamMin, _SGT_FoamMax, grazingFactor * ampFactor);

			if (crestFade > 0.001 && foamAmount > 0.001)
			{
				float2 foamPosA   = mul(_SGT_OceanShoreMatrixA, float4(worldHit, 1.0)).xy * _SGT_FoamScale;
				float2 foamPosB   = mul(_SGT_OceanShoreMatrixB, float4(worldHit, 1.0)).xy * _SGT_FoamScale;

				float  mipBias    = foamDistRatio * 1.0;
				float3 foamTexA   = tex2Dbias(_SGT_ShoreTex, float4(foamPosA, 0.0, mipBias)).xyz;
				float3 foamTexB   = tex2Dbias(_SGT_ShoreTex, float4(foamPosB, 0.0, mipBias)).xyz;
				float3 foamTex    = lerp(foamTexA, foamTexB, _SGT_OceanShoreBlend);

				float  webPattern = saturate(foamTex.b * 0.55 + foamTex.g * 0.35 + foamTex.r * 0.20);

				float  baseCov    = (waveFoam * 1.5 + _SGT_FoamMin) * 0.52;
				float  coverage   = saturate(lerp(baseCov, foamAmount, grazingFactor * ampFactor)) * crestFade;
				float  sharpness  = lerp(max(0.03, _SGT_FoamSharpness), 0.30, foamDistRatio);

				float  fftLace    = smoothstep(1.0 - coverage, 1.0 - coverage + sharpness, webPattern);
				fftCore           = smoothstep(0.65, 0.96, coverage) * lerp(0.30, 0.95, webPattern);
				fftFoam           = saturate(max(fftLace * 0.88, fftCore)) * _SGT_FoamOpacity;
			}
		#endif

		float shoreStr = max(shoreOnly, fftFoam);

		if (shoreStr > 0.001)
		{
			float  foamDense  = saturate(innerCollar * 0.85 + midWeb * 0.45 + fftCore * 0.85);
			float  sunHorizon = dot(planetUp, _SGT_LightDirection[0].xyz);
			float  atmoFade   = smoothstep(-0.08, 0.25, sunHorizon);
			float3 sunsetTint = lerp(float3(1.0, 0.45, 0.2), float3(1.0, 1.0, 1.0), smoothstep(0.0, 0.35, sunHorizon));
			float3 subTint    = saturate(_SGT_OceanSurfaceColor.xyz * 0.65 + _SGT_OceanSurfaceScattering.xyz * 0.25 + 0.35);
			float3 foamTint   = lerp(subTint, float3(0.88, 0.91, 0.94), foamDense);
			float3 nightFoam  = _SGT_ShoreColor.xyz * (_SGT_AmbientColor.xyz * 0.035 + colorWithoutClouds * 0.25);

			s.Albedo          = lerp(s.Albedo, SGT_GradeOceanColor(_SGT_ShoreColor.xyz * foamTint * sunsetTint * atmoFade, 1.0), shoreStr);
			s.Smoothness      = lerp(s.Smoothness, lerp(0.38, 0.14, foamDense), shoreStr);
			d.extraV2F1.xyz   = lerp(d.extraV2F1.xyz, SGT_GradeOceanColor(nightFoam, 1.0) + d.extraV2F1.xyz * (1.0 - shoreStr) * 0.15, shoreStr);
		}

		float3 gradedAtmo = SGT_GradeSkyColor(color.xyz);
		d.extraV2F0.xyz   = 1.0 - color.w;
		d.extraV2F1.xyz   = d.extraV2F1.xyz * (1.0 - color.w) + gradedAtmo * color.w;
	}
	else
	{
		float4 color = SGT_Atmosphere(rayPos, rayDir, rayFar, rayMax, sunDir, _SGT_SkyExposure, dither, 1.0, 1.0);
		SGT_OceanBoostColor(color, rayPos, rayMax, rayFar, lighting);
		SGT_OceanApplyVolumetrics(color, d.screenUV, wdir, wfar, surfaceDistance, sunDir, dither, lighting);

		d.extraV2F0.xyz = 0.0;
		d.extraV2F1.xyz = SGT_GradeSkyColor(color.xyz);
		s.Alpha         = color.w;
	}
}
half4 SSS_FinalColorModifier(half4 color, float4x4 extra)
{
	color.xyz = SGT_GradeOceanColor(color.xyz, 1.0) * extra[0].xyz + extra[1].xyz;
	#if _SSS_HDRP
		color.xyz *= color.w;
	#endif
	return color;
}