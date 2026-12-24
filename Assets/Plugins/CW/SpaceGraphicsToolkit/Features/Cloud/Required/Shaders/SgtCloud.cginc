#include "UnityCG.cginc"
#include "../../../LightAndShadow/Required/Shaders/Resources/SgtLightAndShadow.cginc"
#include "../../../Sky/Required/Shaders/SgtSky.cginc"
#include "../../../../../Shared/SimpleOriginSystem/Scripts/PositionCompression.cginc"
#define __SGT_CUTOFF 0.05
#define __SGT_MARCH_CUTOFF 0.01

SamplerState sampler_point_clamp;
Texture2D    _SGT_SceneDepthTexture;

float SGT_GetLinearEyeDepth(float2 uv) { return _SGT_SceneDepthTexture.SampleLevel(sampler_point_clamp, uv, 0); }

void SGT_Ortho(float3 worldPoint, out float3 worldPos, out float3 worldDir)
{
	float3 forward    = -normalize(UNITY_MATRIX_V[2].xyz);
	float3 planePoint = _WorldSpaceCameraPos;
	float  d          = dot(forward, forward);
	float  t          = dot(planePoint - worldPoint, forward) / d;

	worldPos = worldPoint + forward * t;
	worldDir = forward;
}

float InverseLerpClamped(float a, float b, float value)
{
	return saturate((value - a) / (b - a));
}