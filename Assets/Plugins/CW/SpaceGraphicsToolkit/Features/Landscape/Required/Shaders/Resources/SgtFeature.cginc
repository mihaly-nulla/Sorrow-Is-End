#include "SgtShared.cginc"

struct a2v
{
	float4 vertex    : POSITION;
	float2 texcoord0 : TEXCOORD0;
};

struct v2f
{
	float4 vertex   : SV_POSITION;
	float4 pixel    : TEXCOORD0;
	float2 coord    : TEXCOORD1;
	float4 localPos : TEXCOORD2;
};

struct f2g
{
	float4 rgbo : SV_TARGET0;
	float4 nnes : SV_TARGET1;
};

#define VERTEX_COUNT 243

UNITY_DECLARE_TEX2DARRAY(_CwHeightTopologyAtlas);
UNITY_DECLARE_TEX2DARRAY(_CwMaskTopologyAtlas);
UNITY_DECLARE_TEX2DARRAY(_CwGradientAtlas);
UNITY_DECLARE_TEX2DARRAY(_CwDetailAtlas);

Texture2DArray _CwAlbedoAtlas;
SamplerState sampler_CwAlbedoAtlas;
Texture2DArray _CwNormalAtlas;
SamplerState sampler_CwNormalAtlas;

float4 _CwHeightTopologyAtlasSize;
float4 _CwMaskTopologyAtlasSize;
float4 _CwGradientAtlasSize;
float4 _CwDetailAtlasSize;
float4 _CwAlbedoAtlasSize;
float4 _CwNormalAtlasSize;

sampler2D       _CwNoiseTex;
sampler2D       _CwBufferP;
float4          _CwBufferSize;
float           _CwVertexResolution;
float2          _CwPixelSize;
float4x4        _CwMatrix;
float4          _CwCoords[VERTEX_COUNT];
float3          _CwOffset;

#define ROW_DATA_A   0
#define ROW_DATA_B   1
#define ROW_DATA_C   2
#define ROW_DATA_D   3
#define ROW_DATA_E   4
#define ROW_MATRIX_0 5
#define ROW_MATRIX_1 6
#define ROW_MATRIX_2 7
#define ROW_HOLE_0   8
#define ROW_HOLE_1   9
#define ROW_HOLE_2   10
#define ROW_HOLE_3   11

float4 _CwFeatureRangeDetail;
float4 _CwFeatureRangeFlatten;
float4 _CwFeatureRangeColor;
float4 _CwFeatureRangeTexture;

Texture2D<float4> _CwFeatureTex;

int _CwHoleCount;

float4 CW_LoadFeatureDataA(int i) { return _CwFeatureTex.Load(int3(i, ROW_DATA_A, 0)); }
float4 CW_LoadFeatureDataB(int i) { return _CwFeatureTex.Load(int3(i, ROW_DATA_B, 0)); }
float4 CW_LoadFeatureDataC(int i) { return _CwFeatureTex.Load(int3(i, ROW_DATA_C, 0)); }
float4 CW_LoadFeatureDataD(int i) { return _CwFeatureTex.Load(int3(i, ROW_DATA_D, 0)); }
float4 CW_LoadFeatureDataE(int i) { return _CwFeatureTex.Load(int3(i, ROW_DATA_E, 0)); }
float4 CW_LoadFeatureLayer(int i) { return _CwFeatureTex.Load(int3(i, ROW_MATRIX_0, 0)); }

float4x4 CW_LoadFeatureMatrix(int i)
{
	return float4x4(
		_CwFeatureTex.Load(int3(i, ROW_MATRIX_0, 0)),
		_CwFeatureTex.Load(int3(i, ROW_MATRIX_1, 0)),
		_CwFeatureTex.Load(int3(i, ROW_MATRIX_2, 0)),
		float4(0.0f, 0.0f, 0.0f, 1.0f));
}

float4x4 CW_LoadHoleMatrix(int h, out float shape)
{
	shape = _CwFeatureTex.Load(int3(h, ROW_HOLE_3, 0)).x;

	return float4x4(
		_CwFeatureTex.Load(int3(h, ROW_HOLE_0, 0)),
		_CwFeatureTex.Load(int3(h, ROW_HOLE_1, 0)),
		_CwFeatureTex.Load(int3(h, ROW_HOLE_2, 0)),
		float4(0.0f, 0.0f, 0.0f, 1.0f));
}

float2 CW_Hash12(float x)
{
	// Returns pseudo-random float2 in range [0, 1]
	return frac(sin(float2(x, x + 1.618)) * float2(43758.5453, 22578.1459));
}

float4 CW_SampleTextureArrayGrad(Texture2DArray t, SamplerState s, float2 uv, float index, float2 uvx, float2 uvy, float tile, float noise01)
{
	#if 1
		float  v = noise01 * 8.0; 
		float  i = floor(v);
		float  f = frac(v);
		float4 a = t.SampleGrad(s, float3(uv * tile + CW_Hash12(i + 0.0), index), uvx * tile, uvy * tile);
		float4 b = t.SampleGrad(s, float3(uv * tile + CW_Hash12(i + 1.0), index), uvx * tile, uvy * tile);
	
		return lerp(a, b, smoothstep(0.2, 0.8, f));
	#else
		return t.SampleGrad(s, float3(uv * tile, index), uvx * tile, uvy * tile);
	#endif
}

void CW_ContributeTopo(inout float4 cur, float4 add, float replace, float mask)
{
	cur = lerp(cur, 0.0f, replace * mask) + add * mask;
}

void CW_ContributeStrata(inout float cur, float add, float replace, float mask)
{
	cur = lerp(cur, 0.0f, replace * mask) + add * mask;
}

float4 CW_Load(sampler2D s, float2 t, int x, int y)
{
	return tex2Dlod(s, float4((x + 0.5) * t.x, (y + 0.5) * t.y, 0.0, 0.0));
}

void CW_Vert(a2v i, out v2f o)
{
	int    vertexIndex = round(i.vertex.x);
	float2 coord       = _CwCoords[vertexIndex].xy;
	float  partIndex   = i.vertex.y;
	
	coord.x = (coord.x + partIndex) / 3.0f;
	
	o.coord    = coord;
	o.pixel    = float4(coord * _CwPixelSize, coord * _CwVertexResolution);
	o.localPos = CW_Load(_CwBufferP, _CwBufferSize.zw, vertexIndex, 0);
	o.vertex   = float4(coord * 2.0f - 1.0f, 0.5f, 1.0f);

#if UNITY_UV_STARTS_AT_TOP
	o.vertex.y = -o.vertex.y;
#endif
}

float4 CW_SampleMaskTopology(float4 globalCoord, float2 globalOffset, float maskIndex, float maskInvert, float maskSharpness, float maskShift, float detailIndex, float2 detailTiling, float maskDetailOffset)
{
	float4 maskTopology = float4(0.0f, 0.0f, 1.0f, 1.0f);

	if (maskIndex >= 0.0f)
	{
		float detail = 1.0f;

		if (detailIndex >= 0.0f)
		{
			detail = UNITY_SAMPLE_TEX2DARRAY(_CwDetailAtlas, float3(globalCoord.zw * detailTiling, detailIndex)).x;

			globalCoord.x += sin(detail * 6.2831853f) * maskDetailOffset;
			globalCoord.y += cos(detail * 6.2831853f) * maskDetailOffset;
		}
		
		maskTopology = UNITY_SAMPLE_TEX2DARRAY_LOD(_CwMaskTopologyAtlas, float3(globalCoord.xy + globalOffset * maskShift, maskIndex), 0);

		maskTopology.w = maskTopology.w * 2.0f - 1.0f;

		maskTopology.w = sign(maskTopology.w) * (1 - pow(1 - abs(maskTopology.w), max(1, 1.0f + maskSharpness * detail)));

		maskTopology.w = maskTopology.w * 0.5f + 0.5f;

		maskTopology.xy *= maskTopology.w;

		maskTopology.xyw = lerp(maskTopology.xyw, 1.0f - maskTopology.xyw, maskInvert);
	}

	return maskTopology;
}

float3 CW_CombineNormals(float3 a, float3 b)
{
	return normalize(float3(a.xy + b.xy, a.z * b.z));
}

float CW_CalculateRockStrata(float h)
{
	float3 s = (h * 2 + 23) / float3(10.0, 3.0, 0.7);
	float3 i = floor(s);
	float3 f = smoothstep(0.3, 0.7, frac(s));
	float3 a = frac(sin((i + 0.0) * float3(127.1, 269.5, 419.2)) * 53758.5453);
	float3 b = frac(sin((i + 1.0) * float3(127.1, 269.5, 419.2)) * 53758.5453);
	float  v = dot(lerp(a, b, f), float3(0.5, 0.35, 0.15));
	
	return lerp(0.5, 1.5, v);
}

void CW_ContributeHoles(inout float4 rgbo, inout float4 nnes, float3 localPos)
{
	for (int h = 0; h < _CwHoleCount; h++)
	{
		float    shape;
		float4x4 holeMatrix    = CW_LoadHoleMatrix(h, shape);
		float3   entrancePoint = mul(holeMatrix, float4(localPos, 1.0)).xyz;
		float    circleDist    = dot(entrancePoint.xz, entrancePoint.xz);
		float    boxDist       = max(abs(entrancePoint.x), abs(entrancePoint.z));
		float    finalDist     = lerp(circleDist, boxDist, shape);
		
		if (finalDist < 1.0 && abs(entrancePoint).y < 1.0)
		{
			rgbo = 0.0f;
			nnes = 0.0f;
			
			break;
		}
	}
}

void CW_ApplyDetail(int i, float4 topoCoord, float4 maskCoord, float2 globalOffset, float2 scale, float2 pole2, float angle1, inout float4 finalTopology, inout float finalStrata)
{
	float4 dataB = CW_LoadFeatureDataB(i);
	float4 dataC = CW_LoadFeatureDataC(i);
	float4 dataD = CW_LoadFeatureDataD(i);
	float4 dataE = CW_LoadFeatureDataE(i);

	float  strata           = dataB.x;
	float  heightIndex      = dataB.y;
	float2 heightRange      = dataB.zw;
	float  replace          = dataE.x;
	float  maskIndex        = dataC.x;
	float  maskSharpness    = dataC.y;
	float  maskShift        = dataC.z;
	float  maskInvert       = dataC.w;
	float  maskDetailIndex  = dataD.x;
	float2 maskDetailTiling = dataD.yz;
	float  maskDetailOffset = dataD.w;

	#ifdef CW_TWO_COORDS
		float4 topologyA = UNITY_SAMPLE_TEX2DARRAY(_CwHeightTopologyAtlas, float3(topoCoord.xy, heightIndex)); topologyA.xy -= 0.5;
		float4 topologyB = UNITY_SAMPLE_TEX2DARRAY(_CwHeightTopologyAtlas, float3(topoCoord.zw, heightIndex)); topologyB.xy -= 0.5;
		topologyB.xy = CW_Rotate(topologyB.xy, angle1);
		float4 topology  = topologyA * pole2.x + topologyB * pole2.y;
	#else
		float4 topology = UNITY_SAMPLE_TEX2DARRAY(_CwHeightTopologyAtlas, float3(topoCoord.xy, heightIndex)); topology.xy -= 0.5;
	#endif

	float mask = CW_SampleMaskTopology(maskCoord, globalOffset, maskIndex, maskInvert, maskSharpness, maskShift, maskDetailIndex, maskDetailTiling, maskDetailOffset).w;
	CW_ContributeStrata(finalStrata, strata * topology.w, replace, mask);
	
	topology.xy *= scale * _CwHeightTopologyAtlasSize.xy * 0.5;
	topology.w   = heightRange.x + heightRange.y * topology.w;
	CW_ContributeTopo(finalTopology, topology, replace, mask);
}

void CW_ApplyFlatten(int i, float2 maskCoord, inout float4 finalTopology, inout float finalStrata)
{
	float4 dataA = CW_LoadFeatureDataA(i);
	float4 dataC = CW_LoadFeatureDataC(i);

	float targetHeight  = dataA.x;
	float targetStrata  = dataA.y;
	float flattenHeight = dataA.z;
	float flattenStrata = dataA.w;
	float maskIndex     = dataC.x;
	float maskInvert    = dataC.w;

	float4 maskTopology = float4(0.0f, 0.0f, 1.0f, 1.0f);
	
	if (maskIndex >= 0.0f)
	{
		maskTopology = UNITY_SAMPLE_TEX2DARRAY(_CwMaskTopologyAtlas, float3(maskCoord, maskIndex));
	}
	
	maskTopology.xyz = normalize(float3(maskTopology.xy * (targetHeight - finalTopology.w), 1.0f));
	maskTopology.xyw = lerp(maskTopology.xyw, 1.0f - maskTopology.xyw, maskInvert);
	finalTopology = lerp(finalTopology, float4(maskTopology.xyz, targetHeight), flattenHeight * maskTopology.w);
	finalStrata   = lerp(finalStrata, targetStrata, flattenStrata * maskTopology.w);
}

void CW_ApplyColor(int i, float4 maskCoord, float2 globalOffset, float n, inout float4 finalAlbedo, inout float finalOcclusion, inout float finalEmission, inout float finalSmoothness, float finalStrata)
{
	float4 dataA = CW_LoadFeatureDataA(i);
	float4 dataB = CW_LoadFeatureDataB(i);
	float4 dataC = CW_LoadFeatureDataC(i);
	float4 dataD = CW_LoadFeatureDataD(i);
	float4 dataE = CW_LoadFeatureDataE(i);

	float  variation        = dataA.x;
	float  occlusion        = dataA.y;
	float  strata           = dataA.z;
	float  gradientIndex    = dataA.w;
	float  blur             = dataB.x;
	float  offset           = dataB.y;
	float  smoothnessStr    = dataB.z;
	float  emissionStr      = dataB.w;
	float  maskIndex        = dataC.x;
	float  maskSharpness    = dataC.y;
	float  maskShift        = dataC.z;
	float  maskInvert       = dataC.w;
	float  maskDetailIndex  = dataD.x;
	float2 maskDetailTiling = dataD.yz;
	float  maskDetailOffset = dataD.w;
	float  smoothnessMid    = dataE.x;
	float  smoothnessPow    = dataE.y;
	float  emissionMid      = dataE.z;
	float  emissionPow      = dataE.w;

	float  v  = finalStrata * strata * 0.125f;
	float  ao = pow(1.0f - n, occlusion);
	
	float  mask         = CW_SampleMaskTopology(maskCoord, globalOffset, maskIndex, maskInvert, maskSharpness, maskShift, maskDetailIndex, maskDetailTiling, maskDetailOffset).w;
	float4 detailAlbedo = UNITY_SAMPLE_TEX2DARRAY_LOD(_CwGradientAtlas, float3(variation, offset + v, gradientIndex), blur) * ao;

	float luminosity       = dot(detailAlbedo.xyz, float3(0.2126f, 0.7152f, 0.0722f));
	float smoothnessWeight = saturate(pow(1.0f - abs(luminosity - smoothnessMid), smoothnessPow));
	float emissionWeight   = saturate(pow(1.0f - abs(luminosity - emissionMid), emissionPow));

	finalAlbedo.xyz = lerp(finalAlbedo.xyz, detailAlbedo.xyz, mask);
	finalSmoothness = lerp(finalSmoothness, smoothnessStr, mask * smoothnessWeight);
	finalEmission   = lerp(finalEmission, emissionStr, mask * emissionWeight);
}

void CW_ApplyTexture(int i, float4 maskCoord, float2 globalOffset, float height, float slope, float noiseX, float noiseY, float4 textureCoord, float4 textureCoordX, float4 textureCoordY, float2 pole2, float angle1, inout float4 finalAlbedo, inout float finalOcclusion, inout float finalSmoothness, inout float3 textureNormal, inout float textureHeight, float finalStrata)
{
	float4 dataA = CW_LoadFeatureDataA(i);
	float4 dataB = CW_LoadFeatureDataB(i);
	float4 dataC = CW_LoadFeatureDataC(i);
	float4 dataD = CW_LoadFeatureDataD(i);
	float4 dataE = CW_LoadFeatureDataE(i);

	float  albedoIndex      = dataA.x;
	float  minHeight        = dataA.y;
	float  minHeightFalloff = dataA.z;
	float  maxHeight        = dataA.w;
	float  maxHeightFalloff = dataB.x;
	float  minSlope         = dataB.y;
	float  minSlopeFalloff  = dataB.z;
	float  maxSlope         = dataB.w;
	float  maxSlopeFalloff  = dataC.x;
	float  maskIndex        = dataC.y;
	float  maskSharpness    = dataC.z;
	float  maskInvert       = dataC.w;
	float  maskDetailIndex  = dataD.x;
	float2 maskDetailTiling = dataD.yz;
	float  maskDetailOffset = dataD.w;
	float  maskShift        = dataE.x;
	float  normalIndex      = dataE.y;
	float  strataWeight     = dataE.z;

	float mask = CW_SampleMaskTopology(maskCoord, globalOffset, maskIndex, maskInvert, maskSharpness, maskShift, maskDetailIndex, maskDetailTiling, maskDetailOffset).w;
	
	float minH = saturate((height - minHeight) / minHeightFalloff);
	float maxH = saturate((maxHeight - height) / maxHeightFalloff);
	float minS = saturate((slope - minSlope) / minSlopeFalloff);
	float maxS = saturate((maxSlope - slope) / maxSlopeFalloff);
	
	mask *= lerp(1.0, minH, step(0.0, minHeight)) * lerp(1.0, maxH, step(0.0, maxHeight));
	mask *= lerp(1.0, minS, step(0.0, minSlope )) * lerp(1.0, maxS, step(0.0, maxSlope ));
	
	if (mask < 0.001) return;
	
	float tile = 32.0;
	#ifdef CW_TWO_COORDS
		float4 albedoA = CW_SampleTextureArrayGrad(_CwAlbedoAtlas, sampler_CwAlbedoAtlas, textureCoord.xy, albedoIndex, textureCoordX.xy, textureCoordY.xy, tile, noiseX);
		float4 albedoB = CW_SampleTextureArrayGrad(_CwAlbedoAtlas, sampler_CwAlbedoAtlas, textureCoord.zw, albedoIndex, textureCoordX.zw, textureCoordY.zw, tile, noiseX);
		float4 albedo  = albedoA * pole2.x + albedoB * pole2.y;
		float4 normalA = CW_SampleTextureArrayGrad(_CwNormalAtlas, sampler_CwNormalAtlas, textureCoord.xy, normalIndex, textureCoordX.xy, textureCoordY.xy, tile, noiseX); normalA.xy = normalA.xy * 2.0 - 1.0;
		float4 normalB = CW_SampleTextureArrayGrad(_CwNormalAtlas, sampler_CwNormalAtlas, textureCoord.zw, normalIndex, textureCoordX.zw, textureCoordY.zw, tile, noiseX); normalB.xy = normalB.xy * 2.0 - 1.0; normalB.xy = CW_Rotate(normalB.xy, angle1);
		float4 normal  = normalA * pole2.x + normalB * pole2.y;
	#else
		float4 albedo = CW_SampleTextureArrayGrad(_CwAlbedoAtlas, sampler_CwAlbedoAtlas, textureCoord.xy, albedoIndex, textureCoordX.xy, textureCoordY.xy, tile, noiseX);
		float4 normal = CW_SampleTextureArrayGrad(_CwNormalAtlas, sampler_CwNormalAtlas, textureCoord.xy, normalIndex, textureCoordX.xy, textureCoordY.xy, tile, noiseX); normal.xy = normal.xy * 2.0 - 1.0;
	#endif
	
	float strata = lerp(1.0, CW_CalculateRockStrata(height + noiseY * 0.5), strataWeight);
	albedo.xyz = saturate(albedo.xyz * lerp(0.8, 1.2, noiseX) * strata);

	// Boost contrast of incoming layer's normal.w
	float layerHeight = saturate((normal.w - 0.5) * 2.0);

	if (textureHeight < 0.0)
	{
		textureHeight = layerHeight;
	}

	// Symmetric height difference in [-1, +1]:
	// +1 = high sand peak over low dirt crevice
	// -1 = low sand trough over high dirt lump
	float heightDiff = layerHeight - textureHeight;

	// Allow heightDiff to swing blendDriver across almost the entire [0, 1] mask range
	float endFade     = smoothstep(0.0, 0.05, mask) * (1.0 - smoothstep(0.95, 1.0, mask));
	float blendDriver = mask + heightDiff * 0.95 * endFade;

	// Crisp edge
	float edgeWidth = 0.03;
	mask = smoothstep(0.5 - edgeWidth, 0.5 + edgeWidth, blendDriver);

	if (mask < 0.001) return;

	finalAlbedo.xyz  = lerp(finalAlbedo.xyz, albedo.xyz, mask);
	finalOcclusion   = lerp(finalOcclusion, albedo.w, mask);
	finalSmoothness  = lerp(finalSmoothness, normal.z, mask);
	textureNormal.xy = lerp(textureNormal.xy, normal.xy, mask);
	textureHeight    = lerp(textureHeight, layerHeight, step(0.5, mask));
}

void CW_ContributeTopologyFeatures(inout float4 finalAlbedo, inout float finalOcclusion, inout float finalEmission, inout float finalSmoothness, inout float4 finalTopology, inout float finalStrata, float4x4 coordM, float3 localPos, float4 globalCoord, float2 globalOffset, float2 pole2, float angle1)
{
	int i;
	
	UNITY_LOOP
	for (i = _CwFeatureRangeDetail.x; i < _CwFeatureRangeDetail.y; i++)
	{
		float4 dataA = CW_LoadFeatureDataA(i);
		float scale = dataA.x;
		float tile  = dataA.y;
		float4 topoCoord = mul(coordM, CW_LoadFeatureLayer(i)) * tile + _CwHeightTopologyAtlasSize.zwzw * 0.5f;
		CW_ApplyDetail(i, topoCoord, globalCoord, globalOffset, float2(scale, scale), pole2, angle1, finalTopology, finalStrata);
	}

	UNITY_LOOP
	for (i = _CwFeatureRangeDetail.z; i < _CwFeatureRangeDetail.w; i++)
	{
		float3 featurePoint = mul(CW_LoadFeatureMatrix(i), float4(localPos, 1.0)).xyz;
		float3 featureBound = abs(featurePoint - 0.5f);
		if (max(max(featureBound.x, featureBound.y), featureBound.z) < 0.5f)
		{
			float4 dataA = CW_LoadFeatureDataA(i);
			float2 tiling = dataA.xy;
			float2 scale  = dataA.zw;
			float4 topoCoord = float4(featurePoint.xy * tiling, 0, 0);
			CW_ApplyDetail(i, topoCoord, featurePoint.xyxy, globalOffset, scale, pole2, angle1, finalTopology, finalStrata);
		}
	}

	UNITY_LOOP
	for (i = _CwFeatureRangeFlatten.x; i < _CwFeatureRangeFlatten.y; i++)
	{
		CW_ApplyFlatten(i, globalCoord.xy, finalTopology, finalStrata);
	}

	UNITY_LOOP
	for (i = _CwFeatureRangeFlatten.z; i < _CwFeatureRangeFlatten.w; i++)
	{
		float3 featurePoint = mul(CW_LoadFeatureMatrix(i), float4(localPos, 1.0)).xyz;
		float3 featureBound = abs(featurePoint - 0.5f);
		if (max(max(featureBound.x, featureBound.y), featureBound.z) < 0.5f)
		{
			CW_ApplyFlatten(i, featurePoint.xy, finalTopology, finalStrata);
		}
	}
}

void CW_ContributeColorFeatures(inout float4 finalAlbedo, inout float finalOcclusion, inout float finalEmission, inout float finalSmoothness, inout float4 finalTopology, inout float finalStrata, float4x4 coordM, float3 localPos, float4 globalCoord, float2 globalOffset, float2 pole2, float angle1, float height)
{
	int i;
	float  n     = length(finalTopology.xy);
	float  slope = degrees(atan(length(finalTopology.xy)));
	
	UNITY_LOOP
	for (i = _CwFeatureRangeColor.x; i < _CwFeatureRangeColor.y; i++)
	{
		CW_ApplyColor(i, globalCoord, globalOffset, n, finalAlbedo, finalOcclusion, finalEmission, finalSmoothness, finalStrata);
	}
	
	UNITY_LOOP
	for (i = _CwFeatureRangeColor.z; i < _CwFeatureRangeColor.w; i++)
	{
		float3 featurePoint = mul(CW_LoadFeatureMatrix(i), float4(localPos, 1.0)).xyz;
		float3 featureBound = abs(featurePoint - 0.5f);
		if (max(max(featureBound.x, featureBound.y), featureBound.z) < 0.5f)
		{
			CW_ApplyColor(i, featurePoint.xyxy, globalOffset, n, finalAlbedo, finalOcclusion, finalEmission, finalSmoothness, finalStrata);
		}
	}
	
	float3 textureNormal = float3(0, 0, 1);
	float4 textureCoord  = mul(coordM, float4(0,1,0,0)) + _CwAlbedoAtlasSize.zwzw * 0.5f;
	float4 textureCoordX = ddx(textureCoord);
	float4 textureCoordY = ddy(textureCoord);
	
	#ifdef CW_TWO_COORDS
		float4 noise01A = tex2Dgrad(_CwNoiseTex, textureCoord.xy, textureCoordX.xy, textureCoordY.xy);
		float4 noise01B = tex2Dgrad(_CwNoiseTex, textureCoord.zw, textureCoordX.zw, textureCoordY.zw);
		float4 noise01  = noise01A * pole2.x + noise01B * pole2.y;
	#else
		float4 noise01 = tex2Dgrad(_CwNoiseTex, textureCoord.xy, textureCoordX.xy, textureCoordY.xy);
	#endif
	
	float textureHeight = -1.0;
	float height2 = height + finalStrata;
	
	UNITY_LOOP
	for (i = _CwFeatureRangeTexture.x; i < _CwFeatureRangeTexture.y; i++)
	{
		CW_ApplyTexture(i, globalCoord, globalOffset, height2, slope, noise01.x, noise01.y, textureCoord, textureCoordX, textureCoordY, pole2, angle1, finalAlbedo, finalOcclusion, finalSmoothness, textureNormal, textureHeight, finalStrata);
	}

	UNITY_LOOP
	for (i = _CwFeatureRangeTexture.z; i < _CwFeatureRangeTexture.w; i++)
	{
		float3 featurePoint = mul(CW_LoadFeatureMatrix(i), float4(localPos, 1.0)).xyz;
		float3 featureBound = abs(featurePoint - 0.5f);
		if (max(max(featureBound.x, featureBound.y), featureBound.z) < 0.5f)
		{
			CW_ApplyTexture(i, featurePoint.xyxy, globalOffset, height2, slope, noise01.x, noise01.y, textureCoord, textureCoordX, textureCoordY, pole2, angle1, finalAlbedo, finalOcclusion, finalSmoothness, textureNormal, textureHeight, finalStrata);
		}
	}
	
	textureNormal.z = sqrt(1.0 - textureNormal.x * textureNormal.x - textureNormal.y * textureNormal.y);
	finalTopology.xyz = CW_CombineNormals(finalTopology.xyz, textureNormal);
}

static const float WATER_DEPTH_SHALLOW = 30.0f;
static const float WATER_DEPTH_MAX     = 3000.0f;

sampler2D _SGT_LandscapeSnowMask;
float     _SGT_LandscapeSnowInvert;
float4    _SGT_LandscapeSnowData;

float CW_EncodeWaterAndSnow(float waterDepth, float terrainHeight, float2 snowUV, float2 globalOffset)
{
	if (waterDepth > 0.0f)
	{
		float shallow = waterDepth / (WATER_DEPTH_SHALLOW * 2.0f);
		float deep    = 0.5f + (waterDepth - WATER_DEPTH_SHALLOW) / ((WATER_DEPTH_MAX - WATER_DEPTH_SHALLOW) * 2.0f);
		float isDeep  = step(WATER_DEPTH_SHALLOW, waterDepth);
		return 0.48f - saturate(lerp(shallow, deep, isDeep)) * 0.48f;
	}
	else
	{
		float heightAboveBase = terrainHeight - _SGT_LandscapeSnowData.w;
		snowUV                = saturate(snowUV + globalOffset * _SGT_LandscapeSnowData.z);
		float snowSample      = tex2Dlod(_SGT_LandscapeSnowMask, float4(snowUV, 0.0f, 0.0f)).r;
		snowSample            = lerp(snowSample, 1.0f - snowSample, _SGT_LandscapeSnowInvert);

		float snowMinHeight   = _SGT_LandscapeSnowData.x * (1.0f - snowSample);
		float snowFactor      = saturate((heightAboveBase - snowMinHeight) * _SGT_LandscapeSnowData.y);
		return 0.50f + snowFactor * 0.50f;
	}
}