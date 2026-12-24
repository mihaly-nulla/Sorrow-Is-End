BEGIN_PROPERTIES
	[Header(ALBEDO)]
	[Toggle(_SGT_ALBEDO)]                   _SGT_Albedo("	Enable", Float) = 0

	[Header(LIGHTING)]
	[Toggle(_SGT_LIGHTING)]                 _SGT_Lighting("	Enable", Float) = 0

	[Header(SOLID CORE)]
	[Toggle(_SGT_SOLID_CORE)]               _SGT_SolidCore("	Enable", Float) = 0

	[Header(CROSS SECTION)]
	[KeywordEnum(None, Half, Wedge, Chunk)] _SGT_CrossSection(" ", Float) = 0
	_SGT_CrossSectionPlane1("	Plane 1 (XYZ Normal, W Dist)", Vector) = (1, 0, 0, 0)
	_SGT_CrossSectionPlane2("	Plane 2 (XYZ Normal, W Dist)", Vector) = (0, 1, 0, 0)
	_SGT_CrossSectionPlane3("	Plane 3 (XYZ Normal, W Dist)", Vector) = (0, 0, 1, 0)
	[NoScaleOffset] _SGT_CrossSectionTex("	Gradient Texture", 2D) = "white" {}
	_SGT_CrossSectionCoords("	Coords (XY Start, ZW End)", Vector) = (0, 0.5, 1, 0.5)
	_SGT_CrossSectionEmission("	Emission / Brightness", Float) = 1.0
	_SGT_CrossSectionSoftness("	Edge Softness", Range(0.001, 0.5)) = 0.1
END_PROPERTIES

BEGIN_DEFINES
	#pragma multi_compile __ CW_COMPRESS_POSITIONS
	#pragma shader_feature_local _SGT_ALBEDO_OFF _SGT_ALBEDO
	#pragma shader_feature_local _SGT_LIGHTING_OFF _SGT_LIGHTING
	#pragma shader_feature_local _SGT_SOLID_CORE_OFF _SGT_SOLID_CORE
	#pragma shader_feature_local _SGT_CROSSSECTION_NONE _SGT_CROSSSECTION_HALF _SGT_CROSSSECTION_WEDGE _SGT_CROSSSECTION_CHUNK
END_DEFINES

#pragma instancing_options procedural:SetupInstancing
#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing // BIRP ShadowCaster/Meta pass fix
#endif

#include "SgtSky.cginc"
#include "../../../Cloud/Required/Shaders/SgtCloudShell.cginc"

float4x4 _SGT_ObjectToWorld;
float4x4 _SGT_WorldToObject;

void SetupInstancing()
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

float GetWorldSceneDepth(float2 screenUV)
{
	float depth = SSS_GetSceneWorldDistance(screenUV, SSS_GetSceneDepth(screenUV));
	#if CW_COMPRESS_POSITIONS
		depth = SSS_DecompressWorldDist(depth);
	#endif
	return depth;
}

float4 BlendOver(float4 src, float4 dst)
{
	return src + dst * (1.0f - src.a);
}

float4 EvalSky(float3 ocam, float3 odir, float t0, float t1, float3 sunDir, float dither, float3 lighting, bool starBoost)
{
	float3 rayPos = ocam + odir * t0;
	float  rayFar = SGT_SphereTest(rayPos, odir, 1.0f).y;
	float  rayMax = t1 - t0;
	float4 color  = SGT_Atmosphere(rayPos, odir, rayFar, rayMax, sunDir, _SGT_SkyExposure, dither, 1.0f, 1.0f);

	if (starBoost)
	{
		float skyWeight = rayMax * 1.02f > rayFar;
		float luminance = dot(color.rgb, float3(0.2126f, 0.7152f, 0.0722f));
		float boost     = dot(SGT_GetDensity2(rayPos, 1.0f), 1.0f) * lerp(1.0f, luminance, _SGT_SkyRevealStars) * _SGT_SkyDepthOpaque;
		color.a         = lerp(1.0f, color.a, exp(-boost * skyWeight));
	}

	color.rgb *= lighting;
	color.rgb += _SGT_SkyEmissionColor.rgb * color.a; // Added after lighting
	return color;
}

float4 EvalCut(float3 cutPos, float3 lighting)
{
	float  depth      = saturate(1.0f - length(cutPos));
	float2 cutUV      = lerp(_SGT_CrossSectionCoords.xy, _SGT_CrossSectionCoords.zw, depth);
	float4 crossColor = tex2D(_SGT_CrossSectionTex, cutUV);
	float  edgeFade   = smoothstep(0.0f, max(_SGT_CrossSectionSoftness, 0.0001f), depth);
	float  cutOpacity = (1.0f - exp(-dot(SGT_GetDensity2(cutPos, 1.0f), 1.0f) * 20.0f)) * edgeFade;
	float  cutAlpha   = saturate(crossColor.a * cutOpacity);
	float3 emission   = crossColor.rgb * _SGT_CrossSectionEmission;

	#if _SSS_HDRP
		emission *= max(lighting, GetInverseCurrentExposureMultiplier());
	#endif

	return float4(emission * cutAlpha, cutAlpha);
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
	float3 wdir          = -d.worldSpaceViewDir;
	float  worldEyeDepth = GetWorldSceneDepth(d.screenUV);
	
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = _WorldSpaceCameraPos - d.worldSpaceViewDir * d.extraV2F0.z;
		worldEyeDepth = SSS_ElongateDistance(worldEyeDepth);
	#endif

	float  wfar   = min(distance(_WorldSpaceCameraPos, d.worldSpacePosition), worldEyeDepth);
	float3 tint   = 1.0f;
	float  dither = SGT_DitherFast(d.screenUV);

	float3 ocam = mul(_SGT_WorldToSky, float4(_WorldSpaceCameraPos, 1.0f)).xyz;
	float3 ofar = mul(_SGT_WorldToSky, float4(_WorldSpaceCameraPos + wdir * wfar, 1.0f)).xyz;
	float  omax = distance(ocam, ofar);
	float3 odir = normalize(mul(_SGT_WorldToSky, float4(wdir, 0.0f)).xyz);
	float3 odst = SGT_SphereTest(ocam, odir, 1.0f);

	odst.xy = max(odst.xy, 0.0f);

	#if _SGT_SOLID_CORE
		float3 ihit = SGT_SphereTest(ocam, odir, _SGT_SkyRadius.w);
		omax        = (ihit.z > 0.0f && ihit.x > 0.0f) ? min(ihit.x, omax) : omax;
	#endif

	float tStart = odst.x;
	float tEnd   = min(odst.y, omax);

	#if !_SGT_CROSSSECTION_NONE
		float rawStart = tStart;
		float rawEnd   = tEnd;
		float tStart2  = 0.0f;
		float tEnd2    = 0.0f;

		SGT_ApplyCrossSectionTwoSegments(ocam, odir, rawStart, rawEnd, tStart, tEnd, tStart2, tEnd2);

		if (tStart >= tEnd && tStart2 >= tEnd2)
		{
			s.Albedo = s.Alpha = 0.0f;
			return;
		}
	#else
		if (tStart >= tEnd)
		{
			s.Albedo = s.Alpha = 0.0f;
			return;
		}
	#endif

	#if _SGT_LIGHTING
		float3 sunDir   = normalize(mul(_SGT_WorldToSky, float4(_SGT_LightDirection[0].xyz, 0.0f)).xyz);
		float4 lighting = float4(0.0f, 0.0f, 0.0f, 1.0f);
		for (int i = 0; i < _SGT_LightCount; i++) lighting.rgb += _SGT_LightColor[i].rgb;
	#else
		float3 sunDir   = normalize(ocam + odir * tStart);
		float4 lighting = 1.0f;
	#endif

	#if _SGT_ALBEDO
		float2 uv  = SGT_DirectionToEquirectangular(ocam + odir * tStart);
		float2 uvx = ddx(uv);
		float2 uvy = ddy(uv);
		uvx.x     *= abs(uvx.x) < 0.5f;
		uvy.x     *= abs(uvy.x) < 0.5f;
		tint       = tex2Dgrad(_SGT_SkyAlbedoTex, uv, uvx, uvy).rgb;
	#endif

	float4 volCloudColor   = 0.0f;
	float  volCloudDepth   = 0.0f;
	float4 shellCloudColor = 0.0f;
	float  shellCloudDepth = 0.0f;

	if (_SGT_HasVolumetricClouds > 0.0f) CW_SampleVolumetrics(d.screenUV, wdir, worldEyeDepth, volCloudColor, volCloudDepth);
	if (_SGT_HasVolumetricClouds < 1.0f) SGT_GetShellCloud(_WorldSpaceCameraPos, wdir, wfar, sunDir, dither, lighting, shellCloudColor, shellCloudDepth);

	float4 cloudColor = lerp(shellCloudColor, volCloudColor, _SGT_HasVolumetricClouds);
	float4 color      = 0.0f;

	#if !_SGT_CROSSSECTION_NONE
		if (tStart2 < tEnd2)
		{
			float4 fg = EvalSky(ocam, odir, tStart, tEnd, sunDir, dither, lighting.rgb, false);
			float4 bg = EvalSky(ocam, odir, tStart2, tEnd2, sunDir, dither, lighting.rgb, false);
			fg.rgb   *= fg.a;
			bg.rgb   *= bg.a;
			bg        = BlendOver(EvalCut(ocam + odir * tStart2, lighting.rgb), bg);
			color     = BlendOver(fg, bg);
		}
		else if (tStart < tEnd)
		{
			bool isCutStart = tStart > rawStart + 0.001f;
			bool isCutEnd   = tEnd   < rawEnd   - 0.001f;

			if (isCutStart || isCutEnd)
			{
				float4 atm = EvalSky(ocam, odir, tStart, tEnd, sunDir, dither, lighting.rgb, false);
				float4 cut = EvalCut(ocam + odir * (isCutEnd ? tEnd : tStart), lighting.rgb);
				atm.rgb   *= atm.a;
				color      = isCutStart ? BlendOver(cut, atm) : BlendOver(atm, cut);
			}
			else
			{
				color = EvalSky(ocam, odir, tStart, tEnd, sunDir, dither, lighting.rgb, true);
			}
		}
	#else
		color = EvalSky(ocam, odir, tStart, tEnd, sunDir, dither, lighting.rgb, true);
	#endif

	if (cloudColor.a > 0.0f)
	{
		color.rgb *= color.a;
		color      = BlendOver(cloudColor, color);
		color.rgb /= max(color.a, 1e-6f);
	}

	s.Albedo = SGT_GradeSkyColor(color.rgb * tint);
	s.Alpha  = color.a;

	#if _SSS_HDRP
		s.Emission = s.Albedo;
		s.Albedo   = 0.0f;
	#endif
}