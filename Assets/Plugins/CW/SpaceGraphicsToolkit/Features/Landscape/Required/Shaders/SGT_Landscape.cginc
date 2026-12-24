BEGIN_PROPERTIES
	[KeywordEnum(Square, Sphere)] _SGT_Shape ("Shape", Float) = 0
	_SGT_Occlusion ("Occlusion", Range(0, 1)) = 0
	_SGT_Contrast ("Contrast", Float) = 1.0
	_SGT_Saturation ("Saturation", Float) = 1.0

	[Header(SKY)]
	[Toggle(_SGT_SKY)] _SGT_Sky("	Enable", Float) = 0

	[Header(CLOUDS)]
	[Toggle(_SGT_CLOUDS)] _SGT_Clouds("	Enable", Float) = 0
	[HideInInspector] [NoScaleOffset] _SGT_CloudShadowTex("", 2D) = "black" {}
	[HideInInspector] _SGT_CloudShadowDirection("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_CloudShadowOpacity("", Vector) = (0,0,0,0)

	[Header(OCEAN FADE)]
	[Toggle(_SGT_OCEAN_FADE)] _SGT_OceanFade("	Enable", Float) = 0
	[HideInInspector] _SGT_OceanColor("", Color) = (0,0,0)
	[HideInInspector] _SGT_OceanSmoothness("", Float) = 0
	[HideInInspector] _SGT_OceanLightDirection("", Vector) = (0,0,0,0)

	[Header(WEATHER)]
	[KeywordEnum(Off, Rain, Snow, RainAndSnow)] _SGT_Weather("	Mode", Float) = 0
END_PROPERTIES

BEGIN_CBUFFER
END_CBUFFER

BEGIN_DEFINES
	#pragma shader_feature_local _SGT_SHAPE_SQUARE _SGT_SHAPE_SPHERE
	#pragma shader_feature_local _SGT_CLOUDS_OFF _SGT_CLOUDS
	#pragma shader_feature_local _SGT_OCEAN_FADE_OFF _SGT_OCEAN_FADE
	#pragma shader_feature_local _SGT_SKY_OFF _SGT_SKY
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS
END_DEFINES

#pragma instancing_options procedural:SetupInstancing
#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

#define BATCH_CAPACITY 35
#define VERTEX_COUNT   243

static const float WATER_DEPTH_SHALLOW = 30.0;
static const float WATER_DEPTH_MAX     = 3000.0;

float4 _CwSize;
float4 _CwAtlas;
float4 _CwWeights[VERTEX_COUNT];
float4 _CwCoords[VERTEX_COUNT];

float4 _CwOrigins[BATCH_CAPACITY];
float4 _CwPositionsA[BATCH_CAPACITY];
float4 _CwPositionsB[BATCH_CAPACITY];
float4 _CwPositionsC[BATCH_CAPACITY];

sampler2D DataP;
sampler2D DataA;
sampler2D DataN;

float3   _CwOffset;
float4x4 _CwObjectToWorld;
float4x4 _CwWorldToObject;

float _SGT_Occlusion;
float _SGT_Contrast;
float _SGT_Saturation;

// CLOUDS
sampler2D _SGT_CloudShadowTex;
float3    _SGT_CloudShadowDirection;
float4    _SGT_CloudShadowOpacity;
float4x4  _SGT_CloudShadowMatrix;

// OCEAN FADE
float  _SGT_OceanFade;
float2 _SGT_OceanDensity;
float3 _SGT_OceanColor;
float  _SGT_OceanSmoothness;
float4 _SGT_OceanLightDirection;
float4 _SGT_OceanLightColor;

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif
		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		unity_ObjectToWorld = _CwObjectToWorld;
		unity_WorldToObject = _CwWorldToObject;
	#endif
}

float SGT_SampleCloudDensity(float3 wpos)
{
	float3 cpos = mul(_SGT_CloudShadowMatrix, float4(wpos, 1.0)).xyz;
	float3 chit = SGT_SphereTest(cpos, _SGT_CloudShadowDirection, 1.0);
	float2 uv   = SGT_DirectionToEquirectangular(normalize(cpos + chit.y * _SGT_CloudShadowDirection));
	float  fade = saturate(dot(normalize(cpos), _SGT_CloudShadowDirection) * 10.0);

	return saturate(dot(tex2D(_SGT_CloudShadowTex, uv), _SGT_CloudShadowOpacity)) * fade;
}

void SSS_Vert(inout SSS_VertexData v)
{
	float  vertexIndex = v.position.x;
	float  squareIndex = v.position.y;
	float  batchIndex  = v.instanceID;
	float  batchCol    = batchIndex % _CwAtlas.z;
	float  batchRow    = floor(batchIndex / _CwAtlas.z);
	float3 weights     = _CwWeights[vertexIndex].xyz;
	float2 coord       = _CwCoords[vertexIndex].xy; coord.x /= 3.0;
	float3 position    = _CwPositionsA[batchIndex].xyz * weights.x + _CwPositionsB[batchIndex].xyz * weights.y + _CwPositionsC[batchIndex].xyz * weights.z;

	v.position.xyz = _CwOffset + _CwOrigins[batchIndex].xyz + tex2Dlod(DataP, float4(vertexIndex * _CwSize.x, batchIndex * _CwSize.y, 0.0, 0.0)).xyz;

	#if _SGT_SHAPE_SQUARE
		v.normal  = float3(0, 1, 0);
		v.tangent = float3(1, 0, 0);
	#elif _SGT_SHAPE_SPHERE
		v.normal = normalize(position);
		if (position.x == 0.0 && position.z == 0.0) position.xz += 1e-8;
		v.tangent = normalize(cross(float3(0, 1, 0), normalize(position)));
	#endif

	#if _SGT_OCEAN_FADE
		if (_SGT_OceanFade > 0.0 && length(v.position.xyz - _CwOffset) < _SGT_OceanRadius)
		{
			float3 N = normalize(position);
			float3 V = normalize(_WorldSpaceCameraPos - v.position.xyz);
			float  F = pow(abs(1.0 - saturate(dot(N, V))), 2.0) * _SGT_OceanFade;
			v.position.xyz = lerp(v.position.xyz, _CwOffset + N * _SGT_OceanRadius, F);
		}
	#endif

	float2 pixelS = _CwAtlas.xy * _CwAtlas.zw;
	float  pixelX = batchCol * _CwAtlas.x + coord.x * (_CwAtlas.x - 3.0) + 0.5 + squareIndex * (_CwAtlas.x / 3.0);
	float  pixelY = batchRow * _CwAtlas.y + coord.y * (_CwAtlas.y - 1.0) + 0.5;

	v.extraV2F0.xy = float2(pixelX, pixelY) / pixelS;

	#if CW_COMPRESS_POSITIONS
		float3 wpos   = mul(_CwObjectToWorld, float4(v.position, 1.0)).xyz;
		v.extraV2F0.z = distance(_WorldSpaceCameraPos, wpos);
		v.position    = mul(_CwWorldToObject, float4(SSS_CompressWorld(wpos), 1.0)).xyz;
	#endif
}

float SGT_DecodeWaterDepth(float encoded)
{
	float d       = saturate((0.48 - encoded) / 0.48);
	float shallow = d * (WATER_DEPTH_SHALLOW * 2.0);
	float deep    = WATER_DEPTH_SHALLOW + (d - 0.5) * ((WATER_DEPTH_MAX - WATER_DEPTH_SHALLOW) * 2.0);
	return lerp(shallow, deep, step(0.5, d));
}

float3 SGT_ApplyOceanColor(float3 terrainColor, float depth, float3 waterColor, float2 waterDensity, float waterBlend, float3 ambientColor)
{
	float3 w        = float3(1.0, 0.2, 0.1);
	float3 floorT0  = exp(-w * waterDensity.x * depth);
	float3 floorT1  = exp(-w * waterDensity.y * depth);
	float3 scatter  = waterColor * ambientColor;
	float3 col0     = terrainColor * floorT0 + scatter * (1.0 - floorT0 * floorT0 * floorT0);
	float3 col1     = terrainColor * floorT1 + scatter * (1.0 - floorT1 * floorT1 * floorT1);

	return lerp(col0, col1, waterBlend);
}

float SGT_Bayer4x4(float2 screenPos)
{
	uint2 p = uint2(screenPos * _ScreenParams.xy) & 3u;
	static const float bayer[16] = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 };
	return (bayer[p.x + p.y * 4] + 0.5) / 16.0;
}

float SGT_Fresnel(float3 dir, float3 normal, float airIOR, float waterIOR)
{
	float cosTheta = saturate(dot(dir, normal));
	float f        = (waterIOR / airIOR - 1.0) / (waterIOR / airIOR + 1.0);
	float F0       = f * f;
	return F0 + (1.0 - F0) * pow(1.0 - cosTheta, 5.0);
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = _WorldSpaceCameraPos - d.worldSpaceViewDir * d.extraV2F0.z;
	#endif

	float4 dataA = tex2Dlod(DataA, float4(d.extraV2F0.xy, 0, 0));
	float4 dataN = tex2Dlod(DataN, float4(d.extraV2F0.xy, 0, 0));
	float2 tnorm = dataN.xy * 2.0 - 1.0;
	tnorm.x      = -tnorm.x;

	o.Albedo     = dataA.xyz;
	o.Occlusion  = _SGT_Occlusion;
	o.Emission   = dataA.xyz * dataN.z;
	o.Smoothness = dataN.w;
	o.Metallic   = 0.0;
	o.Normal     = float3(tnorm, sqrt(1.0 - saturate(dot(tnorm, tnorm))));
	o.Alpha      = dataN.x != 0.0 && dataN.y != 0.0;

	const float midGrey = 0.18;
	o.Albedo   = max(0.0, (o.Albedo - midGrey) * _SGT_Contrast + midGrey);
	float luma = dot(o.Albedo, float3(0.2126, 0.7152, 0.0722));
	o.Albedo   = max(0.0, lerp(luma.xxx, o.Albedo, _SGT_Saturation));

	#if _SGT_OCEAN_FADE
		float  fade           = step(dataA.w, 0.48) * step(SGT_Bayer4x4(d.screenUV), _SGT_OceanFade);
		float  depth          = SGT_DecodeWaterDepth(dataA.w);
		float  cameraDistance = distance(d.worldSpacePosition, _WorldSpaceCameraPos);
		float  cameraDist01   = 1.0 - pow(abs(saturate(1.0 - cameraDistance / _SGT_OceanRadius)), 8.0);
		float3 oceanColor     = SGT_ApplyOceanColor(o.Albedo, depth, _SGT_OceanColor, _SGT_OceanDensity, cameraDist01, 1.0);
		float3 opos           = mul(_SGT_WorldToSky, float4(d.worldSpacePosition, 1.0)).xyz;
		float3 onrm           = normalize(opos);
		float3 oview          = normalize(mul(_SGT_WorldToSky, float4(d.worldSpaceViewDir, 0.0)).xyz);
		float  ndotv          = saturate(dot(onrm, oview));
		float  grazing        = saturate(pow(1.0 - ndotv, 2.2) * 0.65 + (1.0 - exp(-cameraDistance * 0.012)) * 0.35);
		float  fresnel        = SGT_Fresnel(oview, onrm, 1.0, 1.33) * saturate(depth * 0.35 + 0.18);
		float3 grazingTint    = normalize(max(_SGT_OceanColor, 1e-4)) * 0.85;
		float3 skyRefl        = SGT_SampleSkyReflection(opos, -reflect(oview, onrm)) * 1.15; // 1.15 matches flat-normal slopeFacing boost
		float  baseSmoothness = min(_SGT_OceanSmoothness, 0.86);
	
		skyRefl *= lerp(float3(1.0, 1.0, 1.0), grazingTint, grazing);

		o.Albedo     = lerp(o.Albedo, oceanColor, fade);
		o.Smoothness = lerp(o.Smoothness, lerp(baseSmoothness, 0.56, grazing), fade);
		o.Normal     = lerp(o.Normal, float3(0.0, 0.0, 1.0), fade);
		o.Occlusion  = lerp(o.Occlusion, 1.0, fade);
		o.Emission   = lerp(o.Emission, skyRefl * fresnel, fade);
		#if _SSS_HDRP
			o.Emission *= lerp(1.0, GetCurrentExposureMultiplier(), fade);
		#endif
	#endif

	#if _SGT_CLOUDS
		float shadow = SGT_SampleCloudDensity(d.worldSpacePosition);
		o.Albedo     = lerp(o.Albedo, 0.0, shadow);
		o.Occlusion  = lerp(o.Occlusion, 0.0, shadow);
	#endif

	#if !_SGT_WEATHER_OFF
		float  oceanDistance;
		float3 oceanNormal;
		SGT_GetOceanData(d.screenUV, oceanDistance, oceanNormal);

		float snowFactor = saturate((dataA.w - 0.50) * 2.0);
		SGT_ApplyWeatherUpDot(d.worldSpacePosition, o.Normal.z, oceanDistance, snowFactor, o.Albedo, o.Normal, o.Smoothness, 0.60, 0.0, _SGT_LandscapeSnowColor.rgb);
	#endif
}