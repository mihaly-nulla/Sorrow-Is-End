//<sss_checksum>71BE1871</sss_checksum>
Shader "Space Graphics Toolkit/LandscapeStaticSingle"
{
Properties
{




	[NoScaleOffset]_MainTex ("Albedo", 2D) = "white" {}
	[NoScaleOffset][Normal]_BumpMap ("Normal", 2D) = "bump" {}
	[NoScaleOffset]_MetallicGlossMap("Metallic (R) Occlusion (G) Smoothness (B) SnowWrap (A)", 2D) = "white" {}
	[NoScaleOffset]_EmissionMap("Emission (RGB)", 2D) = "white" {}

	_Color("Color", Color) = (1,1,1,1)
	_BumpScale("Normal Map Strength", Range(0,5)) = 1
	_Metallic("Metallic", Range(0,1)) = 0
	_GlossMapScale("Smoothness", Range(0,1)) = 1
	_Emission("Emission", Color) = (0,0,0)
	_Tiling("Tiling (XY)", Vector) = (1,1,0,0)

	[HideInInspector] _SGT_SwapData("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_ImpostorDataC("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_TintA("", Color) = (1,1,1,1)
	[HideInInspector] _SGT_TintB("", Color) = (1,1,1,1)

	[Header(SUBSURFACE SCATTERING)]
	[Toggle(_SGT_SUBSURFACE_SCATTERING)] _SGT_SurfsurfaceScattering ("	Enable", Float) = 0
	_SGT_SubsurfaceRange("	Range", Float) = 10

	[Header(CROSS IMPOSTOR)]
	[Toggle(_SGT_CROSS_IMPOSTOR)] _SGT_CrossImpostor ("	Enable", Float) = 0
	_SGT_DitherStart ("	Dither Start", Range(0, 1)) = 0.7
	_SGT_DitherEnd ("	Dither End", Range(0, 1)) = 0.1
	_SGT_BoundsOffset ("	Bounds Offset", Vector) = (0,0,0,0)
	_SGT_BoundsExtents ("	Bounds Extents", Vector) = (1,1,1,0)
	_SGT_AxisWorldHalf0 ("	Axis 0 World Half", Vector) = (1,1,0,0)
	_SGT_AxisWorldHalf1 ("	Axis 1 World Half", Vector) = (1,1,0,0)
	_SGT_AxisWorldHalf2 ("	Axis 2 World Half", Vector) = (1,1,0,0)
	_SGT_Expand ("	Expand", Float) = 0.0

	[Header(WIND ANIMATION)]
	[Toggle(_SGT_WIND)] _SGT_Wind ("	Enable", Float) = 0
	_SGT_WindHeightScale ("	Height Scale", Float) = 1.0
	_SGT_WindCoordCenter ("	Coord Gradient (xy = start/0, zw = end/1)", Vector) = (0,0, 0,0)

	[Header(WEATHER)]
	[KeywordEnum(Off, Rain, Snow, RainAndSnow)] _SGT_Weather("	Mode", Float) = 0
	_SGT_SnowWrap ("	Foliage Snow Wrap", Range(0, 1)) = 0.0


[HideInInspector]_BUILTIN_QueueOffset("Float", Float) = 0
[HideInInspector]_BUILTIN_QueueControl("Float", Float) = -1
}
SubShader
{
Tags
{
// RenderPipeline: <None>
"RenderType"="Opaque"
"BuiltInMaterialType" = "Lit"
"Queue"="AlphaTest"
// DisableBatching: <None>
"ShaderGraphShader"="true"
"ShaderGraphTargetId"="BuiltInLitSubTarget"
}






Pass
{
    Name "BuiltIn Forward"
    Tags
    {
        "LightMode" = "ForwardBase"
    }

// Render State
Cull Back
Blend One Zero
ZTest LEqual
ZWrite On

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_BUILTIN_FORWARD 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma multi_compile_instancing
#pragma multi_compile_fog
#pragma multi_compile_fwdbase
#pragma vertex vert
#pragma fragment frag

// Keywords
#pragma multi_compile _ _SCREEN_SPACE_OCCLUSION
#pragma multi_compile _ LIGHTMAP_ON
#pragma multi_compile _ DIRLIGHTMAP_COMBINED
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
#pragma multi_compile _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS _ADDITIONAL_OFF
#pragma multi_compile _ _ADDITIONAL_LIGHT_SHADOWS
#pragma multi_compile _ _SHADOWS_SOFT
#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
#pragma multi_compile _ SHADOWS_SHADOWMASK
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SHADERPASS_FORWARD
#define BUILTIN_TARGET_API 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if defined(LIGHTMAP_ON)
 float2 lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
 float3 sh;
#endif
 float4 fogFactorAndVertexLight;
 float4 shadowCoord;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 TangentSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
#if defined(LIGHTMAP_ON)
 float2 lightmapUV : INTERP0;
#endif
#if !defined(LIGHTMAP_ON)
 float3 sh : INTERP1;
#endif
 float4 tangentWS : INTERP2;
 float4 texCoord0 : INTERP3;
 float4 texCoord1 : INTERP4;
 float4 color : INTERP5;
 float4 fogFactorAndVertexLight : INTERP6;
 float4 shadowCoord : INTERP7;
 float4 extraV2F0 : INTERP8;
 float3 positionWS : INTERP9;
 float3 normalWS : INTERP10;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
#if defined(LIGHTMAP_ON)
output.lightmapUV = input.lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
output.sh = input.sh;
#endif
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.fogFactorAndVertexLight.xyzw = input.fogFactorAndVertexLight;
output.shadowCoord.xyzw = input.shadowCoord;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
#if defined(LIGHTMAP_ON)
output.lightmapUV = input.lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
output.sh = input.sh;
#endif
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.fogFactorAndVertexLight = input.fogFactorAndVertexLight.xyzw;
output.shadowCoord = input.shadowCoord.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float3 BaseColor;
float3 NormalTS;
float3 Emission;
float Metallic;
float Smoothness;
float Occlusion;
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.BaseColor = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
surface.NormalTS = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
surface.Emission = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
surface.Metallic = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
surface.Smoothness = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
surface.Occlusion = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph
    output.TangentSpaceNormal = float3(0.0f, 0.0f, 1.0f);

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf

    result._ShadowCoord = varyings.shadowCoord;

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    result.sh = varyings.sh;
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    result.lmap.xy = varyings.lightmapUV;
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf
    result.shadowCoord = surfVertex._ShadowCoord;

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    result.sh = surfVertex.sh;
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    result.lightmapUV = surfVertex.lmap.xy;
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/PBRForwardPass.hlsl"

ENDHLSL
}
Pass
{
    Name "BuiltIn ForwardAdd"
    Tags
    {
        "LightMode" = "ForwardAdd"
    }

// Render State
Blend SrcAlpha One, One One
ZWrite Off

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_BUILTIN_FORWARDADD 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma multi_compile_instancing
#pragma multi_compile_fog
#pragma multi_compile_fwdadd_fullshadows
#pragma vertex vert
#pragma fragment frag

// Keywords
#pragma multi_compile _ _SCREEN_SPACE_OCCLUSION
#pragma multi_compile _ LIGHTMAP_ON
#pragma multi_compile _ DIRLIGHTMAP_COMBINED
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
#pragma multi_compile _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS _ADDITIONAL_OFF
#pragma multi_compile _ _ADDITIONAL_LIGHT_SHADOWS
#pragma multi_compile _ _SHADOWS_SOFT
#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
#pragma multi_compile _ SHADOWS_SHADOWMASK
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SHADERPASS_FORWARD_ADD
#define BUILTIN_TARGET_API 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if defined(LIGHTMAP_ON)
 float2 lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
 float3 sh;
#endif
 float4 fogFactorAndVertexLight;
 float4 shadowCoord;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 TangentSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
#if defined(LIGHTMAP_ON)
 float2 lightmapUV : INTERP0;
#endif
#if !defined(LIGHTMAP_ON)
 float3 sh : INTERP1;
#endif
 float4 tangentWS : INTERP2;
 float4 texCoord0 : INTERP3;
 float4 texCoord1 : INTERP4;
 float4 color : INTERP5;
 float4 fogFactorAndVertexLight : INTERP6;
 float4 shadowCoord : INTERP7;
 float4 extraV2F0 : INTERP8;
 float3 positionWS : INTERP9;
 float3 normalWS : INTERP10;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
#if defined(LIGHTMAP_ON)
output.lightmapUV = input.lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
output.sh = input.sh;
#endif
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.fogFactorAndVertexLight.xyzw = input.fogFactorAndVertexLight;
output.shadowCoord.xyzw = input.shadowCoord;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
#if defined(LIGHTMAP_ON)
output.lightmapUV = input.lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
output.sh = input.sh;
#endif
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.fogFactorAndVertexLight = input.fogFactorAndVertexLight.xyzw;
output.shadowCoord = input.shadowCoord.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float3 BaseColor;
float3 NormalTS;
float3 Emission;
float Metallic;
float Smoothness;
float Occlusion;
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.BaseColor = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
surface.NormalTS = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
surface.Emission = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
surface.Metallic = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
surface.Smoothness = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
surface.Occlusion = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph
    output.TangentSpaceNormal = float3(0.0f, 0.0f, 1.0f);

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf

    result._ShadowCoord = varyings.shadowCoord;

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    result.sh = varyings.sh;
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    result.lmap.xy = varyings.lightmapUV;
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf
    result.shadowCoord = surfVertex._ShadowCoord;

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    result.sh = surfVertex.sh;
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    result.lightmapUV = surfVertex.lmap.xy;
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/PBRForwardAddPass.hlsl"

ENDHLSL
}
Pass
{
    Name "BuiltIn Deferred"
    Tags
    {
        "LightMode" = "Deferred"
    }

// Render State
Cull Back
Blend One Zero
ZTest LEqual
ZWrite On

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_BUILTIN_DEFERRED 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 4.5
#pragma multi_compile_instancing
#pragma exclude_renderers nomrt
#pragma multi_compile_prepassfinal
#pragma skip_variants FOG_LINEAR FOG_EXP FOG_EXP2
#pragma vertex vert
#pragma fragment frag

// Keywords
#pragma multi_compile _ LIGHTMAP_ON
#pragma multi_compile _ DIRLIGHTMAP_COMBINED
#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
#pragma multi_compile _ _SHADOWS_SOFT
#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
#pragma multi_compile _ _MIXED_LIGHTING_SUBTRACTIVE
#pragma multi_compile _ _GBUFFER_NORMALS_OCT
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SHADERPASS_DEFERRED
#define BUILTIN_TARGET_API 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if defined(LIGHTMAP_ON)
 float2 lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
 float3 sh;
#endif
 float4 fogFactorAndVertexLight;
 float4 shadowCoord;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 TangentSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
#if defined(LIGHTMAP_ON)
 float2 lightmapUV : INTERP0;
#endif
#if !defined(LIGHTMAP_ON)
 float3 sh : INTERP1;
#endif
 float4 tangentWS : INTERP2;
 float4 texCoord0 : INTERP3;
 float4 texCoord1 : INTERP4;
 float4 color : INTERP5;
 float4 fogFactorAndVertexLight : INTERP6;
 float4 shadowCoord : INTERP7;
 float4 extraV2F0 : INTERP8;
 float3 positionWS : INTERP9;
 float3 normalWS : INTERP10;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
#if defined(LIGHTMAP_ON)
output.lightmapUV = input.lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
output.sh = input.sh;
#endif
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.fogFactorAndVertexLight.xyzw = input.fogFactorAndVertexLight;
output.shadowCoord.xyzw = input.shadowCoord;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
#if defined(LIGHTMAP_ON)
output.lightmapUV = input.lightmapUV;
#endif
#if !defined(LIGHTMAP_ON)
output.sh = input.sh;
#endif
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.fogFactorAndVertexLight = input.fogFactorAndVertexLight.xyzw;
output.shadowCoord = input.shadowCoord.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float3 BaseColor;
float3 NormalTS;
float3 Emission;
float Metallic;
float Smoothness;
float Occlusion;
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.BaseColor = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
surface.NormalTS = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
surface.Emission = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
surface.Metallic = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
surface.Smoothness = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
surface.Occlusion = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph
    output.TangentSpaceNormal = float3(0.0f, 0.0f, 1.0f);

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf

    result._ShadowCoord = varyings.shadowCoord;

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    result.sh = varyings.sh;
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    result.lmap.xy = varyings.lightmapUV;
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf
    result.shadowCoord = surfVertex._ShadowCoord;

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    result.sh = surfVertex.sh;
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    result.lightmapUV = surfVertex.lmap.xy;
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/PBRDeferredPass.hlsl"

ENDHLSL
}
Pass
{
    Name "ShadowCaster"
    Tags
    {
        "LightMode" = "ShadowCaster"
    }

// Render State
Cull Back
Blend One Zero
ZTest LEqual
ZWrite On
ColorMask 0

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_SHADOWCASTER 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma multi_compile_shadowcaster
#pragma vertex vert
#pragma fragment frag

// Keywords
#pragma multi_compile _ _CASTING_PUNCTUAL_LIGHT_SHADOW
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SHADERPASS_SHADOWCASTER
#define BUILTIN_TARGET_API 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
 float4 tangentWS : INTERP0;
 float4 texCoord0 : INTERP1;
 float4 texCoord1 : INTERP2;
 float4 color : INTERP3;
 float4 extraV2F0 : INTERP4;
 float3 positionWS : INTERP5;
 float3 normalWS : INTERP6;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf


    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShadowCasterPass.hlsl"

ENDHLSL
}
Pass
{
    Name "DepthOnly"
    Tags
    {
        "LightMode" = "DepthOnly"
    }

// Render State
Cull Back
Blend One Zero
ZTest LEqual
ZWrite On
ColorMask 0

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_DEPTHONLY 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma multi_compile_instancing
#pragma vertex vert
#pragma fragment frag

// Keywords
// PassKeywords: <None>
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SHADERPASS_DEPTHONLY
#define BUILTIN_TARGET_API 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
 float4 tangentWS : INTERP0;
 float4 texCoord0 : INTERP1;
 float4 texCoord1 : INTERP2;
 float4 color : INTERP3;
 float4 extraV2F0 : INTERP4;
 float3 positionWS : INTERP5;
 float3 normalWS : INTERP6;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf


    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/DepthOnlyPass.hlsl"

ENDHLSL
}
Pass
{
    Name "Meta"
    Tags
    {
        "LightMode" = "Meta"
    }

// Render State
Cull Off

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_META 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma vertex vert
#pragma fragment frag

// Keywords
#pragma shader_feature _ _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SHADERPASS_META
#define BUILTIN_TARGET_API 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
 float4 tangentWS : INTERP0;
 float4 texCoord0 : INTERP1;
 float4 texCoord1 : INTERP2;
 float4 color : INTERP3;
 float4 extraV2F0 : INTERP4;
 float3 positionWS : INTERP5;
 float3 normalWS : INTERP6;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float3 BaseColor;
float3 Emission;
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.BaseColor = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
surface.Emission = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf


    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LightingMetaPass.hlsl"

ENDHLSL
}
Pass
{
    Name "SceneSelectionPass"
    Tags
    {
        "LightMode" = "SceneSelectionPass"
    }

// Render State
Cull Off

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_SCENESELECTIONPASS 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma multi_compile_instancing
#pragma vertex vert
#pragma fragment frag

// Keywords
// PassKeywords: <None>
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS SceneSelectionPass
#define BUILTIN_TARGET_API 1
#define SCENESELECTIONPASS 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
 float4 tangentWS : INTERP0;
 float4 texCoord0 : INTERP1;
 float4 texCoord1 : INTERP2;
 float4 color : INTERP3;
 float4 extraV2F0 : INTERP4;
 float3 positionWS : INTERP5;
 float3 normalWS : INTERP6;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf


    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/DepthOnlyPass.hlsl"

ENDHLSL
}
Pass
{
    Name "ScenePickingPass"
    Tags
    {
        "LightMode" = "Picking"
    }

// Render State
Cull Back

// Debug
// <None>

// --------------------------------------------------
// Pass

HLSLPROGRAM
#define _SSS_PASS_SCENEPICKINGPASS 1

#define _SSS_BIRP 1


// Pragmas
#pragma target 3.0
#pragma multi_compile_instancing
#pragma vertex vert
#pragma fragment frag

// Keywords
// PassKeywords: <None>
// GraphKeywords: <None>

// Defines
#define _NORMALMAP 1
#define _NORMAL_DROPOFF_TS 1
#define ATTRIBUTES_NEED_NORMAL
#define ATTRIBUTES_NEED_TANGENT
#define ATTRIBUTES_NEED_TEXCOORD0
#define ATTRIBUTES_NEED_TEXCOORD1
#define ATTRIBUTES_NEED_TEXCOORD2
#define ATTRIBUTES_NEED_TEXCOORD3
#define ATTRIBUTES_NEED_COLOR
#define VARYINGS_NEED_POSITION_WS
#define VARYINGS_NEED_NORMAL_WS
#define VARYINGS_NEED_TANGENT_WS
#define VARYINGS_NEED_TEXCOORD0
#define VARYINGS_NEED_TEXCOORD1
#define VARYINGS_NEED_COLOR
#define VARYINGS_NEED_CULLFACE
#define FEATURES_GRAPH_VERTEX
/* WARNING: $splice Could not find named fragment 'PassInstancing' */
#define SHADERPASS ScenePickingPass
#define BUILTIN_TARGET_API 1
#define SCENEPICKINGPASS 1
#define _BUILTIN_AlphaClip 1
#define _BUILTIN_ALPHATEST_ON 1
/* WARNING: $splice Could not find named fragment 'DotsInstancingVars' */
#ifdef _BUILTIN_SURFACE_TYPE_TRANSPARENT
#define _SURFACE_TYPE_TRANSPARENT _BUILTIN_SURFACE_TYPE_TRANSPARENT
#endif
#ifdef _BUILTIN_ALPHATEST_ON
#define _ALPHATEST_ON _BUILTIN_ALPHATEST_ON
#endif
#ifdef _BUILTIN_AlphaClip
#define _AlphaClip _BUILTIN_AlphaClip
#endif
#ifdef _BUILTIN_ALPHAPREMULTIPLY_ON
#define _ALPHAPREMULTIPLY_ON _BUILTIN_ALPHAPREMULTIPLY_ON
#endif


// custom interpolator pre-include
/* WARNING: $splice Could not find named fragment 'sgci_CustomInterpolatorPreInclude' */

// Includes
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Shim/Shims.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Texture.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/LegacySurfaceVertex.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/ShaderLibrary/ShaderGraphFunctions.hlsl"

// --------------------------------------------------
// Structs and Packing

// custom interpolators pre packing
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPrePacking' */

struct Attributes
{
 float3 positionOS : POSITION;
 float3 normalOS : NORMAL;
 float4 tangentOS : TANGENT;
 float4 uv0 : TEXCOORD0;
 float4 uv1 : TEXCOORD1;
 float4 uv2 : TEXCOORD2;
 float4 uv3 : TEXCOORD3;
 float4 color : COLOR;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : INSTANCEID_SEMANTIC;
#endif
};
struct Varyings
{
 float4 positionCS : SV_POSITION;
 float3 positionWS;
 float3 normalWS;
 float4 tangentWS;
 float4 texCoord0;
 float4 texCoord1;
 float4 color;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
 float4 extraV2F0;
};
struct SurfaceDescriptionInputs
{
 float3 WorldSpaceNormal;
 float3 WorldSpaceTangent;
 float3 WorldSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 VertexColor;
 float FaceSign;
 float4 extraV2F0;
};
struct VertexDescriptionInputs
{
 float3 ObjectSpaceNormal;
 float3 ObjectSpaceTangent;
 float3 ObjectSpacePosition;
 float4 uv0;
 float4 uv1;
 float4 uv2;
 float4 uv3;
 float4 VertexColor;
};
struct PackedVaryings
{
 float4 positionCS : SV_POSITION;
 float4 tangentWS : INTERP0;
 float4 texCoord0 : INTERP1;
 float4 texCoord1 : INTERP2;
 float4 color : INTERP3;
 float4 extraV2F0 : INTERP4;
 float3 positionWS : INTERP5;
 float3 normalWS : INTERP6;
#if UNITY_ANY_INSTANCING_ENABLED
 uint instanceID : CUSTOM_INSTANCE_ID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
 uint stereoTargetEyeIndexAsBlendIdx0 : BLENDINDICES0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
 uint stereoTargetEyeIndexAsRTArrayIdx : SV_RenderTargetArrayIndex;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
 FRONT_FACE_TYPE cullFace : FRONT_FACE_SEMANTIC;
#endif
};

PackedVaryings PackVaryings (Varyings input)
{
PackedVaryings output;
ZERO_INITIALIZE(PackedVaryings, output);
output.positionCS = input.positionCS;
output.tangentWS.xyzw = input.tangentWS;
output.texCoord0.xyzw = input.texCoord0;
output.texCoord1.xyzw = input.texCoord1;
output.color.xyzw = input.color;
output.extraV2F0.xyzw = input.extraV2F0;
output.positionWS.xyz = input.positionWS;
output.normalWS.xyz = input.normalWS;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}

Varyings UnpackVaryings (PackedVaryings input)
{
Varyings output;
output.positionCS = input.positionCS;
output.tangentWS = input.tangentWS.xyzw;
output.texCoord0 = input.texCoord0.xyzw;
output.texCoord1 = input.texCoord1.xyzw;
output.color = input.color.xyzw;
output.extraV2F0 = input.extraV2F0.xyzw;
output.positionWS = input.positionWS.xyz;
output.normalWS = input.normalWS.xyz;
#if UNITY_ANY_INSTANCING_ENABLED
output.instanceID = input.instanceID;
#endif
#if (defined(UNITY_STEREO_MULTIVIEW_ENABLED)) || (defined(UNITY_STEREO_INSTANCING_ENABLED) && (defined(SHADER_API_GLES3) || defined(SHADER_API_GLCORE)))
output.stereoTargetEyeIndexAsBlendIdx0 = input.stereoTargetEyeIndexAsBlendIdx0;
#endif
#if (defined(UNITY_STEREO_INSTANCING_ENABLED))
output.stereoTargetEyeIndexAsRTArrayIdx = input.stereoTargetEyeIndexAsRTArrayIdx;
#endif
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
output.cullFace = input.cullFace;
#endif
return output;
}


// --------------------------------------------------
// Graph

// Graph Properties
CBUFFER_START(UnityPerMaterial)




	float4 _Color;
	float  _BumpScale;
	float  _Metallic;
	float  _GlossMapScale;
	float3 _Emission;
	float2 _Tiling;

	float2 _SGT_SwapData;
	float4 _SGT_ImpostorDataC;
	float4 _SGT_TintA;
	float4 _SGT_TintB;

	// SUBSURFACE SCATTERING
	float _SGT_SubsurfaceRange;

	// CROSS IMPOSTOR
	float  _SGT_DitherStart;
	float  _SGT_DitherEnd;
	float4 _SGT_BoundsOffset;
	float4 _SGT_BoundsExtents;
	float4 _SGT_AxisWorldHalf0;
	float4 _SGT_AxisWorldHalf1;
	float4 _SGT_AxisWorldHalf2;
	float  _SGT_Expand;

	// WIND ANIMATION
	float  _SGT_WindHeightScale;
	float4 _SGT_WindCoordCenter;

	// WEATHER
	float _SGT_SnowWrap;


CBUFFER_END


// Object and Global properties

// -- Property used by ScenePickingPass
#ifdef SCENEPICKINGPASS
float4 _SelectionID;
#endif

// -- Properties used by SceneSelectionPass
#ifdef SCENESELECTIONPASS
int _ObjectId;
int _PassValue;
#endif

// Graph Includes
// UNITY_SHADER_NO_UPGRADE
float3 SSS_HClipToScreen(float4 v)
{
	float3 uv = v.xyz / v.w;
	#if UNITY_UV_STARTS_AT_TOP
		uv.y = -uv.y;
	#endif
	uv.xy = uv.xy * 0.5 + 0.5;
	return uv;
}

#if _SSS_HDRP
	float3 SSS_WorldToAbsolute(float3 v) { return GetAbsolutePositionWS(v); }
	float3 SSS_AbsoluteToWorld(float3 v) { return GetCameraRelativePositionWS(v); }
#else
	float3 SSS_WorldToAbsolute(float3 v) { return v; }
	float3 SSS_AbsoluteToWorld(float3 v) { return v; }
#endif

float3 SSS_WorldToView(float3 v) { return TransformWorldToView(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToObject(float3 v) { return TransformWorldToObject(SSS_AbsoluteToWorld(v)); }
float3 SSS_WorldToScreen(float3 v) { return SSS_HClipToScreen(TransformWorldToHClip(SSS_AbsoluteToWorld(v))); }
float3 SSS_ObjectToScreen(float3 v) { return SSS_HClipToScreen(TransformObjectToHClip(v)); }
float3 SSS_ObjectToWorld(float3 v) { return SSS_WorldToAbsolute(TransformObjectToWorld(v)); }
float3 SSS_ObjectToView(float3 v) { return TransformWorldToView(TransformObjectToWorld(v)); }
float3 SSS_ScreenToWorld(float3 v) { return SSS_WorldToAbsolute(ComputeWorldSpacePosition(v.xy, v.z, UNITY_MATRIX_I_VP)); }
float3 SSS_ScreenToObject(float3 v) { return SSS_WorldToObject(SSS_ScreenToWorld(v)); }
float3 SSS_ScreenToView(float3 v) { return SSS_WorldToView(SSS_ScreenToWorld(v)); }
float3 SSS_ViewToWorld(float3 v) { return mul(UNITY_MATRIX_I_V, float4(v, 1.0)).xyz; }
float3 SSS_ViewToObject(float3 v) { return TransformWorldToObject(SSS_ViewToWorld(v)); }
float3 SSS_ViewToScreen(float3 v) { return SSS_HClipToScreen(TransformWViewToHClip(v)); }
float3 SSS_ObjectToWorldDir(float3 v)
{
	#if _SSS_BIRP
		return TransformObjectToWorldDir(v);
	#else
		return TransformObjectToWorldDir(v, true);
	#endif
}
float3 SSS_ObjectToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(TransformObjectToWorldDir(v));
	#else
		return TransformWorldToViewDir(TransformObjectToWorldDir(v, false), true);
	#endif
}
float3 SSS_WorldToObjectDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToObjectDir(v);
	#else
		return TransformWorldToObjectDir(v, true);
	#endif
}
float3 SSS_WorldToViewDir(float3 v)
{
	#if _SSS_BIRP
		return TransformWorldToViewDir(v);
	#else
		return TransformWorldToViewDir(v, true);
	#endif
}
float3 SSS_ViewToObjectDir(float3 v)
{
	#if _SSS_URP || _SSS_HDRP
		return SSS_WorldToObjectDir(mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz);
	#else
		return SSS_WorldToObjectDir(mul((float3x3)UNITY_MATRIX_I_V, v));
	#endif
}
float3 SSS_ViewToWorldDir(float3 v)
{
	return mul(UNITY_MATRIX_I_V, float4(v, 0.0)).xyz;
}

#if _SSS_NO_DERIVATIVES
	float3 SSS_GetSceneColor(float2 uv) { return float3(0.0, 0.0, 0.0); }
	float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	float  SSS_GetSceneDepth(float2 uv) { return 0.0; }
#else
	#if _SSS_URP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#elif _SSS_HDRP
		float3 SSS_GetSceneColor(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_COLOR(uv).xyz; }
		float3 SSS_GetSceneColorHD(float2 uv)
		{
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(_SURFACE_TYPE_TRANSPARENT) && defined(SHADERPASS) && (SHADERPASS != SHADERPASS_LIGHT_TRANSPORT) && (SHADERPASS != SHADERPASS_PATH_TRACING) && (SHADERPASS != SHADERPASS_RAYTRACING_VISIBILITY) && (SHADERPASS != SHADERPASS_RAYTRACING_FORWARD)
			return SampleCameraColor(uv, 0);
			#endif
			#if defined(REQUIRE_OPAQUE_TEXTURE) && defined(CUSTOM_PASS_SAMPLING_HLSL) && defined(SHADERPASS) && (SHADERPASS == SHADERPASS_DRAWPROCEDURAL || SHADERPASS == SHADERPASS_BLIT)
			return CustomPassSampleCameraColor(uv, 0);
			#endif
			return float3(0.0, 0.0, 0.0);
		}
	#else
		#if defined(UNITY_DECLARE_OPAQUE_TEXTURE_INCLUDED)
			float3 SSS_GetSceneColor(float2 uv) { return SampleSceneColor(uv); }
		#else
			sampler2D _CameraOpaqueTexture; float3 SSS_GetSceneColor(float2 uv) { return tex2D(_CameraOpaqueTexture, uv).xyz; }
		#endif
		float3 SSS_GetSceneColorHD(float2 uv) { return SSS_GetSceneColor(uv); }
	#endif

	float SSS_GetSceneDepth(float2 uv) { return SHADERGRAPH_SAMPLE_SCENE_DEPTH(uv); }
#endif

float3 SSS_GetSceneWorldPosition(float2 screenUV, float sceneDepth)
{
	#if _SSS_BIRP
		float4 clipPos  = float4(screenUV * 2.0f - 1.0f, 0.0f, 1.0f);
		float4 viewPos  = mul(unity_CameraInvProjection, clipPos);
		float3 worldDir = mul((float3x3)UNITY_MATRIX_I_V, viewPos.xyz);
					
		return _WorldSpaceCameraPos + worldDir * LinearEyeDepth(sceneDepth);
	#else
		float4 clipPos = float4(screenUV * 2.0 - 1.0, sceneDepth, 1.0);
					
		#if UNITY_UV_STARTS_AT_TOP
			clipPos.y = -clipPos.y;
		#endif
					
		float4 worldPos = mul(UNITY_MATRIX_I_VP, clipPos);
					
		worldPos.xyz /= worldPos.w;
					
		#if _SSS_HDRP
			worldPos.xyz = GetAbsolutePositionWS(worldPos.xyz);
		#endif
					
		return worldPos.xyz;
	#endif
}

float SSS_GetSceneWorldDistance(float2 screenUV, float sceneDepth)
{
	return distance(_WorldSpaceCameraPos, SSS_GetSceneWorldPosition(screenUV, sceneDepth));
}

float3 SSS_UnpackNormalScale(float4 c, float s)
{
	#if _SSS_BIRP
		return UnpackScaleNormal(c, s);
	#else
		return UnpackNormalScale(c, s);
	#endif
}

struct SSS_VertexData
{
	float  instanceID;
	float3 position;
	float3 normal;
	float3 tangent;
	float4 color;
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;
	




};

struct SSS_FragmentData
{
	float3 localSpacePosition;
	float3 localSpaceNormal;
	float3 localSpaceTangent;
	
	float3 worldSpacePosition;
	float3 worldSpaceNormal;
	float3 worldSpaceTangent;
	//float tangentSign;

	float3 worldSpaceViewDir;
	//float3 tangentSpaceViewDir;
	
	float4 texcoord0;
	float4 texcoord1;
	float4 texcoord2;
	float4 texcoord3;
	
	float2 screenUV;
	float4 screenPos;

	float4 vertexColor;
	bool isFrontFace;
	
	float4 extraV2F0;
	float4 extraV2F1;
	float4 extraV2F2;
	float4 extraV2F3;
	float4 extraV2F4;
	float4 extraV2F5;
	float4 extraV2F6;
	float4 extraV2F7;

	float3x3 TBNMatrix;
	




};

struct SSS_SurfaceData
{
	float3 Albedo;
	float  Smoothness;
	float3 Normal;
	float3 Emission;
	float  Occlusion;
	float  Metallic;
	float  Alpha;
};

float2 _CW_PositionCompressionData; // x = start distance, y = max distance limit

#define DEBUG_SCALE 0.001
#define SSS_LOG_K          0.0001
#define SSS_MAX_WORLD_DIST 1e27

float SSS_GetCompressionRatio(float worldDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    // no compression nearby
    if (worldDist <= startDist)
        return 1.0;

    float excess = worldDist - startDist;

    float compressedDist =
        startDist +
        (maxDist - startDist) *
        log(1.0 + excess * SSS_LOG_K) /
        log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K);

    return compressedDist / worldDist;
}

float SSS_DecompressWorldDist(float compressedDist)
{
    float startDist = _CW_PositionCompressionData.x;
    float maxDist   = _CW_PositionCompressionData.y;

    if (compressedDist <= startDist)
        return compressedDist;

    float t =
        saturate(
            (compressedDist - startDist) /
            (maxDist - startDist)
        );

    return startDist +
        (
            exp(
                t *
                log(1.0 + SSS_MAX_WORLD_DIST * SSS_LOG_K)
            ) - 1.0
        ) / SSS_LOG_K;
}

float3 SSS_CompressWorld(float3 worldPos, float3 worldCenter, float worldRadius, out float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  farDist    = distance(_WorldSpaceCameraPos, worldCenter) + worldRadius;
    
    ratio = SSS_GetCompressionRatio(farDist);
    
    return _WorldSpaceCameraPos + worldDelta * ratio;
}

float3 SSS_CompressWorld(float3 worldPos) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return _WorldSpaceCameraPos + worldDelta * SSS_GetCompressionRatio(worldDist);
}

float3 SSS_DecompressWorld(float3 worldPos)
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    float  worldDist  = length(worldDelta);
    
    return worldDist > 0.001 ? _WorldSpaceCameraPos + (worldDelta / worldDist) * SSS_DecompressWorldDist(worldDist) : _WorldSpaceCameraPos;
}

float3 SSS_DecompressWorld(float3 worldPos, float ratio) 
{
    float3 worldDelta = worldPos - _WorldSpaceCameraPos;
    return _WorldSpaceCameraPos + worldDelta / ratio;
}

float SSS_ElongateDistance(float worldDist)
{
	float minDist = 10000.0;
	float maxDist = 100000.0;
	float scale   = saturate((worldDist - minDist) / (maxDist - minDist));

	return worldDist * lerp(1.0, 1.2, scale);
}
#define SGT_OCEAN_SHARED 1

float4x4 _SGT_OceanShoreMatrixA;
float4x4 _SGT_OceanShoreMatrixB;
float    _SGT_OceanShoreBlend;

float4x4 _SGT_OceanCausticsMatrixA;
float4x4 _SGT_OceanCausticsMatrixB;
float    _SGT_OceanCausticsBlend;
float3   _SGT_OceanCausticsDirection;

float3   _SGT_OceanOffset;
float    _SGT_OceanRadius;
float4   _SGT_OceanSphereData;
float4   _SGT_OceanPlaneData;

sampler3D _SGT_OceanNoiseTex;

Texture2D _SGT_Volumetrics_OceanNormalTex;
Texture2D _SGT_Volumetrics_OceanTex;
Texture2D _SGT_Volumetrics_CavityTex;

SamplerState sampler_Point_Clamp;

float2 _SGT_OceanFadeOpacity;
float2 _SGT_OceanWaveInvAmplitude;

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveHeight, out float waveFoam, out bool useCavityNormal)
{
	float4 rawNormal = _SGT_Volumetrics_OceanNormalTex.Sample(sampler_Point_Clamp, uv);
	float  rawDist   = _SGT_Volumetrics_OceanTex.Sample(sampler_Point_Clamp, uv).x;
	float2 cavity    = _SGT_Volumetrics_CavityTex.Sample(sampler_Point_Clamp, uv).xy;

	distance        = rawDist; // signed distance to ocean surface (0 = no ocean)
	waveFoam        = 0.0;
	useCavityNormal = false;

	if (dot(rawNormal.xyz, rawNormal.xyz) > 0.0)
	{
		float3 unpacked = rawNormal.xyz * 4.0 - 2.0;
		float  len      = length(unpacked);
		normal          = unpacked / max(len, 1e-5);
		waveFoam        = saturate(len - 1.0);
	}
	else
	{
		normal = float3(0.0, 1.0, 0.0);
	}

	waveHeight = (rawNormal.w * 2.0 - 1.0) / max(_SGT_OceanWaveInvAmplitude.x, 1e-5);

	float cavityNear = cavity.x; // min of front faces (cavity entry along ray)
	float cavityFar  = cavity.y; // max of back  faces (cavity exit  along ray)

	if (distance != 0.0 && cavityFar > 0.0)
	{
		if (distance > 0.0) // Over water
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
			else
			{
				if (cavityNear < distance && cavityFar > distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
		else if (distance < 0.0) // Underwater
		{
			if (cavityNear > cavityFar)
			{
				if (cavityFar < -distance) { distance = cavityFar; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
				else { distance = 0.0; waveHeight = 0.0; waveFoam = 0.0; }
			}
			else
			{
				if (cavityNear < -distance) { distance = -cavityNear; waveHeight = 0.0; waveFoam = 0.0; useCavityNormal = true; }
			}
		}
	}
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out float waveFoam, out bool useCavityNormal)
{
	float dummyHeight;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, waveFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal, out bool useCavityNormal)
{
	float dummyHeight;
	float dummyFoam;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, useCavityNormal);
}

void SGT_GetOceanData(float2 uv, out float distance, out float3 normal)
{
	float dummyHeight;
	float dummyFoam;
	bool  dummyCavity;
	SGT_GetOceanData(uv, distance, normal, dummyHeight, dummyFoam, dummyCavity);
}

float SGT_OceanHenyeyGreenstein(float cosTheta, float g)
{
	float g2    = g * g;
	float denom = 1.0 + g2 - 2.0 * g * cosTheta;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(max(denom, 0.0001), 1.5));
}

void SGT_GetOceanTransmittanceScatter(
	out float3 transmittance,
	out float3 scatter,
	float  waterDepth,
	float3 viewDir,
	float3 sunDir,
	float3 sunColor,
	float3 ambColor,
	float2 cameraDepth,
	float3 waterColor,
	float  waterDensity)
{
	const float3 absorptionWeight = float3(1.0, 0.2, 0.1); // red dies fastest

	float3 extinction = absorptionWeight * waterDensity;   // sigma_t
	float3 scattering = waterColor * extinction;           // deep convergence

	float3 tau     = extinction * waterDepth;
	float  viewCos = abs(viewDir.y);
	float  sunCos  = max(sunDir.y, 0.01);
	float  phase   = SGT_OceanHenyeyGreenstein(dot(viewDir, sunDir), 0.7);

	float sunFactor = (1.0 + viewCos / sunCos);
	float ambFactor = (1.0 + viewCos * 2.0);

	float3 camTransSun = exp(-extinction * cameraDepth.x / sunCos);
	float3 camTransAmb = 1.0 / (1.0 + extinction * cameraDepth.y * 2.0); // rational approx

	float3 sunIntegral = waterDepth / (1.0 + tau * sunFactor);
	float3 ambIntegral = waterDepth / (1.0 + tau * ambFactor);

	transmittance = exp(-tau);

	scatter =
		scattering * sunColor * camTransSun * sunIntegral * phase +
		scattering * ambColor * camTransAmb * ambIntegral * ambFactor;
}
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






#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define WIND_LAYER_COUNT 4
#define BATCH_SIZE       1000
#define ROW_DATA_A       0
#define ROW_DATA_B       1
#define ROW_DATA_C       2

#pragma instancing_options procedural:SetupInstancing

sampler2D _MainTex, _BumpMap, _MetallicGlossMap, _EmissionMap;

#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
	float4x4          _SGT_ObjectToWorld;
	Texture2D<float4> _SGT_ImpostorTex;
#endif

float4 _SGT_TileOpacities[256];
float4 _SGT_WindDataA[WIND_LAYER_COUNT];
float4 _SGT_WindDataB[WIND_LAYER_COUNT];

float GetTileOpacity(int index)
{
	return _SGT_TileOpacities[index >> 2][index & 3];
}

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
		unity_WorldToObject = float4x4(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1);
	#endif
}

float FastSin(float x)
{
	x = x - floor(x * 0.159154943 + 0.5) * 6.283185307;
	float x2 = x * x;
	return x * (1.0 - x2 * (0.166666667 - x2 * (0.008333333 - x2 * 0.000198413)));
}

void ApplyWind(inout float3 worldPos, float weight)
{
	float  w = weight * weight;
	float3 d = 0;

	[unroll]
	for (int i = 0; i < WIND_LAYER_COUNT; i++)
	{
		float phase = dot(worldPos, _SGT_WindDataA[i].xyz) + _SGT_WindDataA[i].w;
		float wave  = 0.60 + 0.35 * FastSin(phase) + 0.12 * FastSin(phase * 2.3 + 1.7);
		d += _SGT_WindDataB[i].xyz * (wave * _SGT_WindDataB[i].w);
	}

	worldPos += d * w;
}

float Bayer8(float2 p)
{
	uint2 i  = (uint2)p & 7u;
	uint  xr = i.x ^ i.y;
	uint  v  = (xr & 1u) << 5u | (i.y & 1u) << 4u | (xr & 2u) << 2u | (i.y & 2u) << 1u | (xr & 4u) >> 1u | (i.y & 4u) >> 2u;
	return (v + 0.5) / 64.0;
}

void GetSun(out float3 lightDir, out float3 color)
{
	lightDir = float3(0.5, 0.5, 0);
	color    = 1;
	#if _SSS_HDRP
		if (_DirectionalLightCount > 0)
		{
			DirectionalLightData light = _DirectionalLightDatas[0];
			lightDir = -light.forward.xyz;
			color    = light.color;
		}
	#elif _SSS_BIRP
		lightDir = normalize(_WorldSpaceLightPos0.xyz);
		color    = _LightColor0.rgb;
	#elif _SSS_URP
		Light light = GetMainLight();
		lightDir = light.direction;
		color    = light.color;
	#endif
}

void ApplyLeafFakeLighting(float3 N, float3 L, float3 V, float3 lightColor, float sssFactor, float thickness, inout float3 albedo, inout float3 emission)
{
	float  lightMask    = saturate(dot(lightColor, float3(0.299, 0.587, 0.114)));
	float3 backLitDir   = normalize(-L + N * 0.2);
	float  transmission = (pow(abs(saturate(dot(V, backLitDir))), 4.0) * 2.5 + 0.05 * lightMask) * sssFactor * thickness;
	float3 sssColor     = float3(0.6, 0.8, 0.2) * lightColor;
	float3 ambientFill  = lerp(float3(0.08, 0.12, 0.02), float3(0.06, 0.08, 0.14), saturate(N.y * 0.5 + 0.5)) * albedo * sssFactor * 0.5 * lightMask;

	albedo   *= 1.0 + saturate(1.0 - saturate(dot(N, L))) * sssFactor * 0.3 * lightMask;
	emission += (transmission + saturate(dot(-N, L)) * thickness * sssFactor * 0.3) * sssColor + ambientFill;
}

float4x4 BuildTRS(float4 posScale, float4 q)
{
	float x = q.x, y = q.y, z = q.z, w = q.w;
	float x2 = x + x, y2 = y + y, z2 = z + z;
	float xx = x * x2, xy = x * y2, xz = x * z2;
	float yy = y * y2, yz = y * z2, zz = z * z2;
	float wx = w * x2, wy = w * y2, wz = w * z2;
	float s  = posScale.w;

	return float4x4(
		s * (1 - (yy + zz)), s * (xy - wz),       s * (xz + wy),       posScale.x,
		s * (xy + wz),       s * (1 - (xx + zz)), s * (yz - wx),       posScale.y,
		s * (xz - wy),       s * (yz + wx),       s * (1 - (xx + yy)), posScale.z,
		0,                   0,                   0,                   1);
}

float LinearGradient01(float2 uv, float4 coords)
{
	float2 dir = coords.zw - coords.xy;
	return saturate(dot(uv - coords.xy, dir) / max(dot(dir, dir), 1e-6));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float windWeight = saturate(v.position.y * _SGT_WindHeightScale) + LinearGradient01(v.texcoord0.xy, _SGT_WindCoordCenter);
	float boundsMinY = _SGT_BoundsOffset.y - _SGT_BoundsExtents.y;
	v.extraV2F1.x    = saturate((v.position.y - boundsMinY) / max(_SGT_BoundsExtents.y * 2.0, 1e-4));

	#if _SGT_CROSS_IMPOSTOR
		v.position += v.normal * _SGT_Expand;
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		float4   dataA       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_A, 0));
		float4   dataB       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_B, 0));
		float4   instC       = _SGT_ImpostorTex.Load(int3(unity_InstanceID, ROW_DATA_C, 0));
		float4x4 combinedMat = mul(_SGT_ObjectToWorld, BuildTRS(dataA, dataB));
		float3   pivotWS     = float3(combinedMat[0][3], combinedMat[1][3], combinedMat[2][3]);
		float    colorScalar = instC.z;

		v.position    = mul(combinedMat, float4(v.position, 1.0)).xyz;
		v.normal      = normalize(mul((float3x3)combinedMat, v.normal));
		v.tangent.xyz = normalize(mul((float3x3)combinedMat, v.tangent.xyz));

		#if _SGT_WIND
			ApplyWind(v.position, windWeight);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - (pivotWS + mul((float3x3)combinedMat, _SGT_BoundsOffset.xyz)));
			float3 localX    = normalize(float3(combinedMat[0][0], combinedMat[1][0], combinedMat[2][0]));
			float3 localY    = normalize(float3(combinedMat[0][1], combinedMat[1][1], combinedMat[2][1]));
			float3 localZ    = normalize(float3(combinedMat[0][2], combinedMat[1][2], combinedMat[2][2]));
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float  opacity  = abs(instC.w) * GetTileOpacity(instC.y);
		float  isPrefab = step(instC.w, 0.0);
	#else
		float3 pivotWS     = SSS_ObjectToWorld(float3(0.0, 0.0, 0.0));
		float  colorScalar = _SGT_ImpostorDataC.z;

		#if _SGT_WIND
			float3 positionW = SSS_ObjectToWorld(v.position);
			ApplyWind(positionW, windWeight);
			v.position = SSS_WorldToObject(positionW);
		#endif

		#if _SGT_CROSS_IMPOSTOR
			float3 viewDirWS = normalize(_WorldSpaceCameraPos - SSS_ObjectToWorld(_SGT_BoundsOffset.xyz));
			float3 localX    = normalize(SSS_ObjectToWorld(float3(1,0,0)) - pivotWS);
			float3 localY    = normalize(SSS_ObjectToWorld(float3(0,1,0)) - pivotWS);
			float3 localZ    = normalize(SSS_ObjectToWorld(float3(0,0,1)) - pivotWS);
			v.extraV2F0.xyz  = abs(float3(dot(viewDirWS, localX), dot(viewDirWS, localY), dot(viewDirWS, localZ))) * (1.0 + colorScalar);
		#else
			v.extraV2F0.xyz = float3(colorScalar, 0.0, 0.0);
		#endif

		float opacity = 1.0;
	#endif

	float dist = distance(pivotWS, _WorldSpaceCameraPos);
	float fade = (_SGT_SwapData.x > 0.0) ? saturate((_SGT_SwapData.x - dist) * _SGT_SwapData.y) : 1.0;

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		v.extraV2F0.w = opacity * (1.0 - (fade * isPrefab));
	#else
		v.extraV2F0.w  = (opacity > 0.0) ? (1.0 - (opacity * fade)) : 0.0;
		v.extraV2F0.w -= step(0.001, v.extraV2F0.w) * 0.02;
	#endif

	#if CW_COMPRESS_POSITIONS
		v.position = SSS_WorldToObject(SSS_CompressWorld(SSS_ObjectToWorld(v.position)));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = SSS_DecompressWorld(d.worldSpacePosition);
		d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	#endif

	float2 uv       = d.texcoord0.xy * _Tiling;
	float4 texMain  = tex2D(_MainTex, uv);
	float4 gloss    = tex2D(_MetallicGlossMap, uv);
	float4 bump     = tex2D(_BumpMap, uv);
	float4 glow     = tex2D(_EmissionMap, uv);
	float2 screenPx = d.screenPos.xy / d.screenPos.w * _ScreenParams.xy;

	float3 sunDir, sunCol;
	GetSun(sunDir, sunCol);

	#if _SGT_CROSS_IMPOSTOR
		float  vecLen      = length(d.extraV2F0.xyz);
		float  colorScalar = saturate(vecLen - 1.0);
		float3 absDots     = d.extraV2F0.xyz / max(vecLen, 1e-4);
	#else
		float  colorScalar = d.extraV2F0.x;
	#endif

	float3 tint  = lerp(_SGT_TintA.rgb * _SGT_TintA.a, _SGT_TintB.rgb * _SGT_TintB.a, colorScalar);
	o.Albedo     = texMain.rgb * _Color.rgb * tint;
	o.Normal     = SSS_UnpackNormalScale(bump, _BumpScale);
	o.Metallic   = gloss.r * _Metallic;
	o.Occlusion  = gloss.g;
	o.Smoothness = gloss.b * _GlossMapScale;
	o.Emission   = glow.rgb * _Emission;
	o.Alpha      = texMain.a * _Color.a;

	#if !_SGT_CROSS_IMPOSTOR
		o.Normal.xy = d.isFrontFace ? o.Normal.xy : -o.Normal.xy;
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		#if _SGT_CROSS_IMPOSTOR
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * -unity_WorldTransformParams.w;
			float  canopyH             = d.extraV2F1.x;
		#else
			float3 worldSpaceBitangent = cross(d.worldSpaceNormal, d.worldSpaceTangent) * unity_WorldTransformParams.w;
			float  canopyH             = lerp(d.extraV2F1.x, d.vertexColor.x, 0.5);
		#endif

		float3 worldNormal   = normalize(o.Normal.x * d.worldSpaceTangent + o.Normal.y * worldSpaceBitangent + o.Normal.z * d.worldSpaceNormal);
		float3 preSnowAlbedo = o.Albedo;
		SGT_ApplyWeather(d.worldSpacePosition, worldNormal, oceanDistance, o.Albedo, o.Normal, o.Smoothness, gloss.a * _SGT_SnowWrap, canopyH);
		float  snowCoverage  = saturate(length(o.Albedo - preSnowAlbedo) * 2.0);
	#else
		float snowCoverage = 0.0;
	#endif

	#if _SGT_SUBSURFACE_SCATTERING
		float weight = saturate(1.0 - distance(d.worldSpacePosition, _WorldSpaceCameraPos) / _SGT_SubsurfaceRange) * (1.0 - snowCoverage);
		ApplyLeafFakeLighting(d.worldSpaceNormal, sunDir, d.worldSpaceViewDir, sunCol, d.vertexColor.x, pow(abs(texMain.y), 1.5) * weight, o.Albedo, o.Emission);
	#endif

	#if _SGT_CROSS_IMPOSTOR && !_SSS_PASS_SHADOWCASTER
		int    axis       = (int)(d.texcoord1.x * 6.0 + 0.25) / 2;
		float3 areas      = float3(_SGT_AxisWorldHalf0.x * _SGT_AxisWorldHalf0.y, _SGT_AxisWorldHalf1.x * _SGT_AxisWorldHalf1.y, _SGT_AxisWorldHalf2.x * _SGT_AxisWorldHalf2.y);
		float3 areaWeight = areas / max(max(areas.x, max(areas.y, areas.z)), 1e-4);
		float3 importance = absDots * areaWeight;
		float  dominance  = importance[axis] / max(max(importance.x, max(importance.y, importance.z)), 1e-4);
		float  blend      = pow(abs(smoothstep(_SGT_DitherEnd, _SGT_DitherStart, dominance)), lerp(2.5, 1.0, areaWeight[axis]));

		o.Alpha *= absDots[axis] > 0.02 && blend > Bayer8(screenPx + axis * float2(37.0, 53.0));
	#endif

	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		o.Alpha      *= step(Bayer8(screenPx), d.extraV2F0.w);
		o.Smoothness *= 0;
	#else
		o.Alpha      *= step(d.extraV2F0.w, Bayer8(screenPx));
	#endif
}


void Vert_float
	(
	float  iInstanceID,
	float3 iPosition,
	float3 iNormal,
	float3 iTangent,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,

	out float3 oPosition,
	out float3 oNormal,
	out float3 oTangent,
	out float4 oExtraV2F0,
	out float4 oExtraV2F1,
	out float4 oExtraV2F2,
	out float4 oExtraV2F3,
	out float4 oExtraV2F4,
	out float4 oExtraV2F5,
	out float4 oExtraV2F6,
	out float4 oExtraV2F7
	)
{
	SSS_VertexData v = (SSS_VertexData)0;
	
	v.instanceID = iInstanceID;
	v.position   = iPosition;
	v.normal     = iNormal;
	v.tangent    = iTangent;
	v.color      = iColor;
	v.texcoord0  = iTexcoord0;
	v.texcoord1  = iTexcoord1;
	v.texcoord2  = iTexcoord2;
	v.texcoord3  = iTexcoord3;
	v.extraV2F0  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F1  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F2  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F3  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F4  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F5  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F6  = float4(0.0, 0.0, 0.0, 0.0);
	v.extraV2F7  = float4(0.0, 0.0, 0.0, 0.0);
	
	SSS_Vert(v);
	
	oPosition  = v.position;
	oNormal    = v.normal;
	oTangent   = v.tangent;
	oExtraV2F0 = v.extraV2F0;
	oExtraV2F1 = v.extraV2F1;
	oExtraV2F2 = v.extraV2F2;
	oExtraV2F3 = v.extraV2F3;
	oExtraV2F4 = v.extraV2F4;
	oExtraV2F5 = v.extraV2F5;
	oExtraV2F6 = v.extraV2F6;
	oExtraV2F7 = v.extraV2F7;
}

void Frag_float
	(
	inout float3 iPosition,
	inout float3 iNormal,
	inout float3 iTangent,
	bool   iIsFrontFace,
	float4 iColor,
	float4 iTexcoord0,
	float4 iTexcoord1,
	float4 iTexcoord2,
	float4 iTexcoord3,
	float4 iExtraV2F0,
	float4 iExtraV2F1,
	float4 iExtraV2F2,
	float4 iExtraV2F3,
	float4 iExtraV2F4,
	float4 iExtraV2F5,
	float4 iExtraV2F6,
	float4 iExtraV2F7,

	out float4x4 oExtra,
	out float3   oAlbedo,
	out float    oSmoothness,
	out float3   oNormal,
	out float3   oEmission,
	out float    oOcclusion,
	out float    oMetallic,
	out float    oAlpha
	)
{
	SSS_SurfaceData  s = (SSS_SurfaceData)0;
	SSS_FragmentData d = (SSS_FragmentData)0;
	
	s.Albedo = 1.0;
	s.Smoothness = 0.5;
	s.Normal = float3(0.0, 0.0, 1.0);
	s.Emission = float3(0.0, 0.0, 0.0);
	s.Occlusion = 0.0;
	s.Metallic = 0.0;
	s.Alpha = 1.0;
	
	iPosition = SSS_WorldToAbsolute(iPosition);
	
	d.localSpacePosition = SSS_WorldToObject(iPosition);
	d.localSpaceNormal   = normalize(SSS_WorldToObjectDir(iNormal));
	d.localSpaceTangent  = normalize(SSS_WorldToObjectDir(iTangent));
	
	d.worldSpacePosition = iPosition;
	d.worldSpaceNormal   = iNormal;
	d.worldSpaceTangent  = iTangent;
	//d.tangentSign;
	
	d.worldSpaceViewDir  = normalize(_WorldSpaceCameraPos - d.worldSpacePosition);
	//d.tangentSpaceViewDir;
	
	d.texcoord0 = iTexcoord0;
	d.texcoord1 = iTexcoord1;
	d.texcoord2 = iTexcoord2;
	d.texcoord3 = iTexcoord3;
	
	d.screenPos = float4(SSS_WorldToScreen(iPosition), 1.0);
	d.screenUV  = d.screenPos.xy;

	d.vertexColor = iColor;
	d.isFrontFace = iIsFrontFace;
	
	d.extraV2F0 = iExtraV2F0;
	d.extraV2F1 = iExtraV2F1;
	d.extraV2F2 = iExtraV2F2;
	d.extraV2F3 = iExtraV2F3;
	d.extraV2F4 = iExtraV2F4;
	d.extraV2F5 = iExtraV2F5;
	d.extraV2F6 = iExtraV2F6;
	d.extraV2F7 = iExtraV2F7;

	d.TBNMatrix = float3x3(d.worldSpaceTangent, normalize(cross(d.worldSpaceNormal, d.worldSpaceTangent)), d.worldSpaceNormal);
	
	SSS_Frag(s, d);
	
	iPosition = SSS_AbsoluteToWorld(d.worldSpacePosition); iNormal = d.worldSpaceNormal; iTangent = d.worldSpaceTangent; // Write back
	
	oExtra      = float4x4(d.extraV2F0, d.extraV2F1, d.extraV2F2, d.extraV2F3);
	oAlbedo     = s.Albedo;
	oSmoothness = s.Smoothness;
	oNormal     = s.Normal;
	oEmission   = s.Emission;
	oOcclusion  = s.Occlusion;
	oMetallic   = s.Metallic;
	oAlpha      = s.Alpha;
}




	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS



// Graph Functions

void UnityGetInstanceID_float(out float Out)
{
#if UNITY_ANY_INSTANCING_ENABLED
    Out = unity_InstanceID;
#else
    Out = 0;
#endif
}

// Custom interpolators pre vertex
/* WARNING: $splice Could not find named fragment 'CustomInterpolatorPreVertex' */

// Graph Vertex
struct VertexDescription
{
float3 Position;
float3 Normal;
float3 Tangent;
float4 extraV2F0;
};

VertexDescription VertexDescriptionFunction(VertexDescriptionInputs IN)
{
VertexDescription description = (VertexDescription)0;
float _InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float;
UnityGetInstanceID_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float);
float4 _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4 = IN.uv0;
float4 _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4 = IN.uv1;
float4 _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4 = IN.uv2;
float4 _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4 = IN.uv3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
float3 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4;
float4 _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4;
Vert_float(_InstanceID_388f9fc3d77b463295d3bf8312844287_Out_0_Float, IN.ObjectSpacePosition, IN.ObjectSpaceNormal, IN.ObjectSpaceTangent, IN.VertexColor, _UV_ccc703dc3bdd420e8a8a4aa0607d4ec4_Out_0_Vector4, _UV_46571950324b44e8bf8895f08abd191f_Out_0_Vector4, _UV_ba4ef72275334f08b9b01fedf9da0065_Out_0_Vector4, _UV_255ab3a515d14af686e70c40d04416e6_Out_0_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F1_8_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F2_13_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F3_14_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F4_15_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F5_16_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F6_17_Vector4, _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F7_18_Vector4);
description.Position = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oPosition_0_Vector3;
description.Normal = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oNormal_5_Vector3;
description.Tangent = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oTangent_6_Vector3;
description.extraV2F0 = _VertCustomFunction_c06714ff508d45fab2f28a5dcfca5564_oExtraV2F0_7_Vector4;
return description;
}

// Custom interpolators, pre surface
#ifdef FEATURES_GRAPH_VERTEX
Varyings CustomInterpolatorPassThroughFunc(inout Varyings output, VertexDescription input)
{
output.extraV2F0 = input.extraV2F0;
return output;
}
#define CUSTOMINTERPOLATOR_VARYPASSTHROUGH_FUNC
#endif

// Graph Pixel
struct SurfaceDescription
{
float Alpha;
float AlphaClipThreshold;
};

SurfaceDescription SurfaceDescriptionFunction(SurfaceDescriptionInputs IN)
{
SurfaceDescription surface = (SurfaceDescription)0;
float _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean = max(0, IN.FaceSign.x);
float4 _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4 = IN.uv0;
float4 _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4 = IN.uv1;
float4x4 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3;
float3 _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float;
float _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
Frag_float(IN.WorldSpacePosition, IN.WorldSpaceNormal, IN.WorldSpaceTangent, _IsFrontFace_5b03f99e2e7841c3a7d2ae306590b576_Out_0_Boolean, IN.VertexColor, _UV_c1e39353e82e434da821b9bdc4338e4b_Out_0_Vector4, _UV_64d51b5974bc4ecf849e7307e6de2727_Out_0_Vector4, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), IN.extraV2F0, float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), float4 (0, 0, 0, 0), _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oExtra_23_Matrix4, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlbedo_0_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oSmoothness_5_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oNormal_6_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oEmission_7_Vector3, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oOcclusion_8_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oMetallic_9_Float, _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float);
surface.Alpha = _FragCustomFunction_a9f9336e3bc541cd8ae52be701d51fdc_oAlpha_10_Float;
surface.AlphaClipThreshold = 0.5;
return surface;
}

// --------------------------------------------------
// Build Graph Inputs

VertexDescriptionInputs BuildVertexDescriptionInputs(Attributes input)
{
    VertexDescriptionInputs output;
    ZERO_INITIALIZE(VertexDescriptionInputs, output);

    output.ObjectSpaceNormal =                          input.normalOS;
    output.ObjectSpaceTangent =                         input.tangentOS.xyz;
    output.ObjectSpacePosition =                        input.positionOS;
    output.uv0 =                                        input.uv0;
    output.uv1 =                                        input.uv1;
    output.uv2 =                                        input.uv2;
    output.uv3 =                                        input.uv3;
    output.VertexColor =                                input.color;

    return output;
}
SurfaceDescriptionInputs BuildSurfaceDescriptionInputs(Varyings input)
{
    SurfaceDescriptionInputs output;
    ZERO_INITIALIZE(SurfaceDescriptionInputs, output);

    output.extraV2F0 = input.extraV2F0;

    // must use interpolated tangent, bitangent and normal before they are normalized in the pixel shader.
    float3 unnormalizedNormalWS = input.normalWS;
    const float renormFactor = 1.0 / length(unnormalizedNormalWS);


    output.WorldSpaceNormal = renormFactor * input.normalWS.xyz;      // we want a unit length Normal Vector node in shader graph

    // to preserve mikktspace compliance we use same scale renormFactor as was used on the normal.
    // This is explained in section 2.2 in "surface gradient based bump mapping framework"
    output.WorldSpaceTangent = renormFactor * input.tangentWS.xyz;

    output.WorldSpacePosition = input.positionWS;

    #if UNITY_UV_STARTS_AT_TOP
    #else
    #endif


    output.uv0 = input.texCoord0;
    output.uv1 = input.texCoord1;
    output.VertexColor = input.color;
#if defined(SHADER_STAGE_FRAGMENT) && defined(VARYINGS_NEED_CULLFACE)
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN output.FaceSign =                    IS_FRONT_VFACE(input.cullFace, true, false);
#else
#define BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#endif
    BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN
#undef BUILD_SURFACE_DESCRIPTION_INPUTS_OUTPUT_FACESIGN

        return output;
}

void BuildAppDataFull(Attributes attributes, VertexDescription vertexDescription, inout appdata_full result)
{
    result.vertex     = float4(attributes.positionOS, 1);
    result.tangent    = attributes.tangentOS;
    result.normal     = attributes.normalOS;
    result.texcoord   = attributes.uv0;
    result.texcoord1  = attributes.uv1;
    result.texcoord2  = attributes.uv2;
    result.texcoord3  = attributes.uv3;
    result.color      = attributes.color;
    result.vertex     = float4(vertexDescription.Position, 1);
    result.normal     = vertexDescription.Normal;
    result.tangent    = float4(vertexDescription.Tangent, 0);
    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
}

void VaryingsToSurfaceVertex(Varyings varyings, inout v2f_surf result)
{
    result.pos = varyings.positionCS;
    result.worldPos = varyings.positionWS;
    result.worldNormal = varyings.normalWS;
    // World Tangent isn't an available input on v2f_surf


    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogCoord = varyings.fogFactorAndVertexLight.x;
        COPY_TO_LIGHT_COORDS(result, varyings.fogFactorAndVertexLight.yzw);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(varyings, result);
}

void SurfaceVertexToVaryings(v2f_surf surfVertex, inout Varyings result)
{
    result.positionCS = surfVertex.pos;
    result.positionWS = surfVertex.worldPos;
    result.normalWS = surfVertex.worldNormal;
    // viewDirectionWS is never filled out in the legacy pass' function. Always use the value computed by SRP
    // World Tangent isn't an available input on v2f_surf

    #if UNITY_ANY_INSTANCING_ENABLED
    #endif
    #if UNITY_SHOULD_SAMPLE_SH
    #if !defined(LIGHTMAP_ON)
    #endif
    #endif
    #if defined(LIGHTMAP_ON)
    #endif
    #ifdef VARYINGS_NEED_FOG_AND_VERTEX_LIGHT
        result.fogFactorAndVertexLight.x = surfVertex.fogCoord;
        COPY_FROM_LIGHT_COORDS(result.fogFactorAndVertexLight.yzw, surfVertex);
    #endif

    DEFAULT_UNITY_TRANSFER_VERTEX_OUTPUT_STEREO(surfVertex, result);
}

// --------------------------------------------------
// Main

#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/ShaderPass.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/Varyings.hlsl"
#include "Packages/com.unity.shadergraph/Editor/Generation/Targets/BuiltIn/Editor/ShaderGraph/Includes/DepthOnlyPass.hlsl"

ENDHLSL
}
}
CustomEditor "UnityEditor.ShaderGraph.GenericShaderGraphMaterialGUI"
CustomEditorForRenderPipeline "UnityEditor.Rendering.BuiltIn.ShaderGraph.BuiltInLitGUI" ""
FallBack "Hidden/Shader Graph/FallbackError"
}