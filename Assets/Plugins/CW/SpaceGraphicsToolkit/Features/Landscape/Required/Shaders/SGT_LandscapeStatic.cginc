BEGIN_PROPERTIES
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
END_PROPERTIES

BEGIN_CBUFFER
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
END_CBUFFER

BEGIN_DEFINES
	#pragma shader_feature_local _SGT_SUBSURFACE_SCATTERING
	#pragma shader_feature_local _SGT_CROSS_IMPOSTOR
	#pragma shader_feature_local _SGT_WIND
	#pragma shader_feature_local _SGT_WEATHER_OFF _SGT_WEATHER_RAIN _SGT_WEATHER_SNOW _SGT_WEATHER_RAINANDSNOW
	#pragma multi_compile __ CW_COMPRESS_POSITIONS
END_DEFINES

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