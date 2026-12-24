BEGIN_PROPERTIES
	[HideInInspector] _SGT_Brightness("", Float) = 0
	[HideInInspector] _SGT_WrapSize("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_Offset("", Vector) = (0,0,0)
	[HideInInspector] _SGT_StretchDirection("", Vector) = (0,0,0,0)
	
	[HideInInspector] _SGT_RainTex("", 2D) = "white" {}
	[HideInInspector] _SGT_RainData("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_RainAmount("", Float) = 1

	[HideInInspector] _SGT_SnowTex("", 2D) = "white" {}
	[HideInInspector] _SGT_SnowData("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_SnowSway("", Vector) = (0,0,0,0)
	
	[Header(CLOUDS)]
	[Toggle(_SGT_CLOUDS)] _SGT_Clouds("	Enable", Float) = 0
	[HideInInspector] [NoScaleOffset] _SGT_CloudTex("", 2D) = "black" {}
	[HideInInspector] _SGT_CloudOpacity("", Vector) = (0.0, 0.0, 0.0, 0.0)
	[HideInInspector] _SGT_CloudWarp("", Float) = 0
END_PROPERTIES

BEGIN_CBUFFER
END_CBUFFER

BEGIN_DEFINES
	#pragma shader_feature_local _SGT_CLOUDS_OFF _SGT_CLOUDS
END_DEFINES

float3   _SGT_Offset;
float    _SGT_Brightness;
float4   _SGT_WrapSize;
float4   _SGT_StretchDirection;

sampler2D _SGT_RainTex;
float4    _SGT_RainData;   // x: Speed, y: Brightness, z: Length, w: Thickness
float     _SGT_RainAmount;
float3    _SGT_CameraVelocity;
float4    _SGT_CameraVelocityData;

sampler2D _SGT_SnowTex;
float4    _SGT_SnowData;   // x: Speed, y: Brightness, z: Size, w: Amount
float4    _SGT_SnowSway;   // x: Freq, y: Amp

sampler2D _SGT_CloudTex;
float4    _SGT_CloudOpacity;
float     _SGT_CloudWarp;
float4x4  _SGT_CloudMatrix;

sampler2D _SGT_PrecipitationDepthTex;
float4x4  _SGT_PrecipitationDepthMatrix;
float     _SGT_PrecipitationExists;

float SGT_SampleCloudDensity(float3 wpos, float bias)
{
	float3 p = normalize(mul(_SGT_CloudMatrix, float4(wpos, 1.0f)).xyz);
	float2 w = float2(-p.x, p.y);
	float2 z = normalize(w) * pow(length(w), 1.0f / (_SGT_CloudWarp + 1.0f));
	return saturate(dot(tex2Dbias(_SGT_CloudTex, float4(z * 0.5f + 0.5f, 0, bias)), _SGT_CloudOpacity));
}

void SSS_Vert(inout SSS_VertexData v)
{
	float3 wcam = _WorldSpaceCameraPos;
	float  seed = v.texcoord0.w;
	
	float totalIntensity = _SGT_RainAmount + _SGT_SnowData.w;
	float snowRatio      = totalIntensity > 0.0f ? _SGT_SnowData.w / totalIntensity : 0.0f;
	float spawnProb      = step(frac(seed * 7.13f), totalIntensity);
	float isSnow         = step(frac(seed * 17.17f), snowRatio); // Discrete 0 or 1 per particle based on snow ratio
	
	float currentSpeed = lerp(_SGT_RainData.x, _SGT_SnowData.x, isSnow);
	float fallSpeed    = lerp(0.8f, 1.2f, seed) * currentSpeed;
	float fallOffset   = _Time.y * fallSpeed;
	
	float3 virtualWcam = wcam - _SGT_StretchDirection.xyz * fallOffset * _SGT_WrapSize.x;
	float3 wcam_snap   = virtualWcam + frac((virtualWcam - _SGT_Offset) * _SGT_WrapSize.y) * _SGT_WrapSize.x;
	float3 ocam_snap   = SSS_WorldToObject(wcam_snap);
	
	float3 localCenter = frac(v.position - ocam_snap * _SGT_WrapSize.y + 0.5f) - 0.5f;
	localCenter *= _SGT_WrapSize.x;
	
	float3 refAxis     = abs(_SGT_StretchDirection.y) < 0.999f ? float3(0.0f, 1.0f, 0.0f) : float3(1.0f, 0.0f, 0.0f);
	float3 baseSwayDir = normalize(cross(_SGT_StretchDirection.xyz, refAxis));
	float3 orthoSwayDir = cross(_SGT_StretchDirection.xyz, baseSwayDir);

	float swayRotSin = sin(seed * 6.2831853f);
	float swayRotCos = cos(seed * 6.2831853f);
	float3 particleSwayDirA = baseSwayDir * swayRotCos + orthoSwayDir * swayRotSin;
	float3 particleSwayDirB = orthoSwayDir * swayRotCos - baseSwayDir * swayRotSin;

	float tSway = _Time.y * _SGT_SnowSway.x + seed * 6.2831853f;
	float swayA = sin(tSway);
	float swayB = cos(tSway * 1.73f + seed * 13.7f) * 0.5f;
	localCenter += (particleSwayDirA * swayA + particleSwayDirB * swayB) * (_SGT_SnowSway.y * isSnow);

	float3 camVel       = _SGT_CameraVelocity * _SGT_CameraVelocityData.x;
	float  camSpeed     = length(camVel);
	float3 cappedCamVel = camSpeed > _SGT_CameraVelocityData.y ? (camVel / camSpeed) * _SGT_CameraVelocityData.y : camVel;

	float3 relativeVel   = _SGT_StretchDirection.xyz * fallSpeed - cappedCamVel;
	float  relativeSpeed = length(relativeVel);

	float3 finalStretchDir = relativeVel / max(0.0001f, relativeSpeed);
	float  speedMultiplier = relativeSpeed / max(0.0001f, fallSpeed);
	float  stretchFactor   = lerp(speedMultiplier, lerp(1.0f, speedMultiplier, 0.25f), isSnow);

	float3 ocam = SSS_WorldToObject(wcam);
	float3 view = normalize(ocam - localCenter);
	float3 up   = cross(finalStretchDir, view);

	float edgeDist = max(abs(localCenter.x), max(abs(localCenter.y), abs(localCenter.z))) / _SGT_WrapSize.x;
	float wrapFade = smoothstep(0.5f, 0.3f, edgeDist);

	float weatherMask      = saturate(totalIntensity);
	float currentBoost     = lerp(0.4f, 2.0f, weatherMask);
	float snowSizeJitter   = lerp(0.55f, 1.45f, frac(seed * 23.41f));
	float currentLength    = lerp(_SGT_RainData.z, _SGT_SnowData.z * snowSizeJitter, isSnow) * currentBoost;
	float currentThickness = lerp(_SGT_RainData.w, _SGT_SnowData.z * snowSizeJitter, isSnow) * currentBoost;

	v.position = localCenter;
	v.position += finalStretchDir * (-v.texcoord0.y) * (currentLength * stretchFactor) * spawnProb;
	v.position -= normalize(up) * v.texcoord0.z * currentThickness * spawnProb;

	v.extraV2F0.x = lerp(_SGT_RainData.y, _SGT_SnowData.y, isSnow);
	v.extraV2F0.x *= wrapFade;
	v.extraV2F0.x *= spawnProb;

	float stretchFade = 1.0f / max(1.0f, stretchFactor * _SGT_CameraVelocityData.z);
	v.extraV2F0.x *= stretchFade;

	v.extraV2F0.y = isSnow;
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	float finalColor = d.extraV2F0.x;
	float isSnow     = d.extraV2F0.y;
	
	float2 texUV = d.texcoord0.xy * 0.5f + 0.5f;
	float4 rainTex = tex2D(_SGT_RainTex, texUV);
	float4 snowTex = tex2D(_SGT_SnowTex, texUV);
	float4 weatherTex = lerp(rainTex, snowTex, isSnow);
	
	finalColor *= weatherTex.a;
	
	#if SGT_OCEAN_SHARED
		float  surfaceDistance;
		float3 surfaceNormal;
		SGT_GetOceanData(d.screenUV, surfaceDistance, surfaceNormal);

		float cameraDistance = distance(d.worldSpacePosition, _WorldSpaceCameraPos);
		bool isAboveOrNoWater = (surfaceDistance == 0.0) || (surfaceDistance > 0.0 && surfaceDistance > cameraDistance); // Mask particles underwater

		finalColor *= isAboveOrNoWater;
	#endif
	
	#if _SGT_CLOUDS
		float shadow2 = SGT_SampleCloudDensity(_WorldSpaceCameraPos - d.worldSpaceViewDir * 10.0f, 10.0f);
		finalColor *= 1.0f - shadow2;
	#endif
	
	#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
		finalColor *= GetCurrentExposureMultiplier();
		finalColor *= 0.25;
	#endif
	
	o.Albedo = weatherTex.rgb * _SGT_Brightness;
	o.Alpha  = weatherTex.a * finalColor;
	
	if (_SGT_PrecipitationExists > 0.0)
	{
		float3 gridPos = mul(_SGT_PrecipitationDepthMatrix, float4(d.worldSpacePosition, 1.0f)).xyz;

		if (gridPos.x >= 0.0f && gridPos.x <= 1.0f && gridPos.y >= 0.0f && gridPos.y <= 1.0f)
		{
			float groundDist = tex2D(_SGT_PrecipitationDepthTex, gridPos.xy).r;
			o.Alpha *= step(gridPos.z, groundDist);
		}
	}
}