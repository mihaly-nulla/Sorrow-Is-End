#include "UnityCG.cginc"

float  _SGT_TAABlend;
float3 _SGT_StepData;
float3 _SGT_CameraPos;
float3 _SGT_OldCameraPos;
float4 _SGT_ColorMap_TexelSize;
float4 _SGT_AnimationData;

float4x4 _SGT_WorldToLocal;
float4x4 _SGT_LocalToWorld;
float4x4 _SGT_OldWorldToLocal;
float4x4 _SGT_OldLocalToWorld;
float4x4 _SGT_OldViewProj;
float4   _SGT_OldViewportRect; // xy = minUV, zw = maxUV
float3   _SGT_VolumeSize;

float3 _SGT_QuadCorner0;
float3 _SGT_QuadCorner1;
float3 _SGT_QuadCorner2;
float3 _SGT_QuadCorner3;

float3 _SGT_OldQuadCorner0;
float3 _SGT_OldQuadCorner1;
float3 _SGT_OldQuadCorner2;
float3 _SGT_OldQuadCorner3;

float3 _SGT_VolumeCenter;
float  _SGT_VolumeRadius;

float4 _SGT_CheckerboardOffset;
float4 _SGT_CheckerboardData;
float4 _SGT_AccumData; // Frame accumulation data (x = count, y = valid, zw = low-res size)

sampler2D _SGT_ColorMap;
sampler2D _SGT_DepthMap;
sampler2D _SGT_OldColorMap;
sampler2D _SGT_OldDepthMap;

struct a2v
{
	fixed4 vertex   : POSITION;
	float2 texcoord : TEXCOORD0;
};

struct f2g
{
	fixed4 color : SV_Target0;
	float4 depth : SV_Target1;
};

struct v2f
{
	float4 pos : SV_POSITION;
	float2 uv  : TEXCOORD0;
};

void Vert(a2v v, out v2f o)
{
	o.pos = UnityObjectToClipPos(v.vertex);
	o.uv  = v.texcoord;
}

float GetRandom01(float3 seed)
{
	return frac(sin(dot(seed, float3(12.9898, 78.233, 45.164))) * 43758.5453);
}

float3 SGT_GetQuadWorldFarPoint(float2 uv)
{
	float3 bottom = lerp(_SGT_QuadCorner0, _SGT_QuadCorner1, uv.x);
	float3 top    = lerp(_SGT_QuadCorner3, _SGT_QuadCorner2, uv.x);
	return lerp(bottom, top, uv.y);
}

float SGT_Jitter(float2 uv)
{
	float2 px = floor(uv * (_SGT_CheckerboardOffset.zw / max(1.0, _SGT_CheckerboardData.x)));
	return frac(dot(px, float2(0.75487766, 0.56984029)) + _SGT_CheckerboardData.y * 0.61803398875);
}

float3 SGT_RGB2YCoCg(float3 rgb)
{
	return float3(
		 0.25 * rgb.r + 0.50 * rgb.g + 0.25 * rgb.b,
		 0.50 * rgb.r - 0.50 * rgb.b,
		-0.25 * rgb.r + 0.50 * rgb.g - 0.25 * rgb.b
	);
}

float3 SGT_YCoCg2RGB(float3 ycocg)
{
	return float3(
		ycocg.x + ycocg.y - ycocg.z,
		ycocg.x + ycocg.z,
		ycocg.x - ycocg.y - ycocg.z
	);
}

float4 SGT_SampleHistoryCatmullRom(sampler2D tex, float2 uv, float4 texelSize)
{
	float2 samplePos = uv * texelSize.zw;
	float2 tc = floor(samplePos - 0.5) + 0.5;
	float2 f = samplePos - tc;
	float2 f2 = f * f;

	float2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	float2 w1 = 1.0 + f2 * (-2.5 + 1.5 * f);
	float2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	float2 w3 = f2 * (-0.5 + 0.5 * f);

	float2 w12 = w1 + w2;
	float2 tc12 = (tc + w2 / w12) * texelSize.xy;
	float2 tc0 = (tc - 1.0) * texelSize.xy;
	float2 tc3 = (tc + 2.0) * texelSize.xy;

	float4 color = 0;
	color += tex2Dlod(tex, float4(tc12.x, tc0.y, 0, 0)) * (w12.x * w0.y);
	color += tex2Dlod(tex, float4(tc0.x, tc12.y, 0, 0)) * (w0.x * w12.y);
	color += tex2Dlod(tex, float4(tc12.x, tc12.y, 0, 0)) * (w12.x * w12.y);
	color += tex2Dlod(tex, float4(tc3.x, tc12.y, 0, 0)) * (w3.x * w12.y);
	color += tex2Dlod(tex, float4(tc12.x, tc3.y, 0, 0)) * (w12.x * w3.y);

	float weightSum = (w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y);
	return color / max(weightSum, 0.00001);
}

bool SGT_IsInvalid(float4 v)
{
	return any((asuint(v) & 0x7f800000u) == 0x7f800000u);
}

float4 SGT_ClipToAABB(float4 histCol, float4 cMin, float4 cMax, float4 m1)
{
	float4 center = 0.5 * (cMax + cMin);
	float4 extents = 0.5 * (cMax - cMin) + 0.00001;
	float4 offset = histCol - center;
	float4 ts = abs(offset / extents);
	float maxT = max(max(ts.x, ts.y), max(ts.z, ts.w));
	
	if (maxT > 1.0)
	{
		return center + offset / maxT;
	}
	return histCol;
}

void SGT_ApplyTAA(float2 uv, out float4 outColor, out float outDepth)
{
	float2 tx        = _SGT_ColorMap_TexelSize.xy;
	float2 minCurrUV = tx * 0.5;
	float2 maxCurrUV = 1.0 - minCurrUV;

	float4 histTexelSize = float4(1.0 / _SGT_CheckerboardOffset.zw, _SGT_CheckerboardOffset.zw);
	float2 minHistUV     = histTexelSize.xy * 0.5;
	float2 maxHistUV     = 1.0 - minHistUV;

	float cb = max(1.0, _SGT_CheckerboardData.x);

	float2 currUV;
	if (cb > 1.0)
	{
		float2 blockIdx = floor((uv * _SGT_CheckerboardOffset.zw) / cb);
		currUV = clamp((blockIdx + 0.5) * tx, minCurrUV, maxCurrUV);
	}
	else
	{
		currUV = clamp(uv, minCurrUV, maxCurrUV);
	}

	float4 currCol = tex2Dlod(_SGT_ColorMap, float4(currUV, 0, 0));
	if (SGT_IsInvalid(currCol)) currCol = float4(0, 0, 0, 0);

	float rawDep  = tex2Dlod(_SGT_DepthMap, float4(currUV, 0, 0)).r;
	float currDep = (currCol.a > 0.001 && !SGT_IsInvalid(float4(rawDep, 0, 0, 0))) ? rawDep : 0.0;

	// Reproject using un-jittered screen UV and previous frame's ViewProjection matrix
	float3 worldFarPt  = SGT_GetQuadWorldFarPoint(uv);
	float3 worldRayDir = normalize(worldFarPt - _SGT_CameraPos);
	float3 worldPos    = (currDep > 0.0001) ? (_SGT_CameraPos + worldRayDir * currDep) : worldFarPt;

	float3 localPos     = mul(_SGT_WorldToLocal, float4(worldPos, 1.0)).xyz;
	float3 histWorldPos = mul(_SGT_OldLocalToWorld, float4(localPos, 1.0)).xyz;

	float4 oldClip      = mul(_SGT_OldViewProj, float4(histWorldPos, 1.0));
	float  invW         = 1.0 / max(abs(oldClip.w), 0.00001);
	float2 oldScreenUV  = (oldClip.xy * invW) * 0.5 + 0.5;

	// Remap full-screen UV into the previous frame's cropped quad UV space
	float2 oldRectSpan  = max(_SGT_OldViewportRect.zw - _SGT_OldViewportRect.xy, 0.00001);
	float2 projUV       = (oldScreenUV - _SGT_OldViewportRect.xy) / oldRectSpan;

	bool isOutOfBounds   = (oldClip.w <= 0.0 || projUV.x < 0.0 || projUV.x > 1.0 || projUV.y < 0.0 || projUV.y > 1.0);
	float2 reprojectedUV = clamp(projUV, minHistUV, maxHistUV);

	float4 rawHist    = SGT_SampleHistoryCatmullRom(_SGT_OldColorMap, reprojectedUV, histTexelSize);
	bool histCorrupt  = SGT_IsInvalid(rawHist);
	if (histCorrupt) rawHist = currCol;

	float rawHistDep  = tex2Dlod(_SGT_OldDepthMap, float4(reprojectedUV, 0, 0)).r;
	float histDepVal  = (rawHist.a > 0.001) ? rawHistDep : 0.0;

	float3 oldHistWorldFarPt  = lerp(lerp(_SGT_OldQuadCorner0, _SGT_OldQuadCorner1, reprojectedUV.x),
									 lerp(_SGT_OldQuadCorner3, _SGT_OldQuadCorner2, reprojectedUV.x), 
									 reprojectedUV.y);
	float3 oldHistWorldRayDir = normalize(oldHistWorldFarPt - _SGT_OldCameraPos);
	float3 histWorldPosOld    = _SGT_OldCameraPos + oldHistWorldRayDir * histDepVal;
	float3 histLocalPos       = mul(_SGT_OldWorldToLocal, float4(histWorldPosOld, 1.0)).xyz;
	float3 histCurrWorldPos   = mul(_SGT_LocalToWorld, float4(histLocalPos, 1.0)).xyz;
	float currFrameHistDep    = (histDepVal > 0.0001) ? length(histCurrWorldPos - _SGT_CameraPos) : 0.0;

	if (currCol.a < 0.001 && (rawHist.a < 0.001 || isOutOfBounds))
	{
		outColor = 0.0;
		outDepth = 0.0;
		return;
	}

	// 3x3 Neighborhood Variance & Depth Bounds
	float4 m1 = 0, m2 = 0;
	float  dMin = currDep, dMax = currDep;
	
	[unroll]
	for (int x = -1; x <= 1; x++)
	{
		[unroll]
		for (int y = -1; y <= 1; y++)
		{
			float2 smpUV = clamp(currUV + float2(x, y) * tx, minCurrUV, maxCurrUV);
			float4 col   = tex2Dlod(_SGT_ColorMap, float4(smpUV, 0, 0));
			if (SGT_IsInvalid(col)) col = currCol;
			
			col = clamp(col, 0.0, 65504.0);
			
			float4 ycocg = float4(SGT_RGB2YCoCg(col.rgb), col.a);
			float  dep   = tex2Dlod(_SGT_DepthMap, float4(smpUV, 0, 0)).r;

			m1   += ycocg;
			m2   += ycocg * ycocg;
			dMin  = min(dMin, dep);
			dMax  = max(dMax, dep);
		}
	}

	m1 /= 9.0; 
	m2 /= 9.0;

	// Use projUV (unclamped) vs uv so stationary equals exact 0.0, with a wider pixel window for rotation
	float2 screenVelocity = (uv - projUV) * histTexelSize.zw;
	float  motionFactor   = saturate(length(screenVelocity) / 12.0);

	// Widen gamma when stationary so ray-march jitter variance can converge without re-introducing banding,
	// and keep enough headroom during motion so volumetric noise isn't over-clamped
	float4 sigma = sqrt(max(0.0, m2 - m1 * m1));
	float  gamma = lerp(cb > 1.0 ? 3.5 : 3.0, 1.25, motionFactor);
	float4 cMin  = m1 - gamma * sigma;
	float4 cMax  = m1 + gamma * sigma;

	bool depthDisocclusion = (currDep > 0.0001 != histDepVal > 0.0001);
	bool historyUsable     = (_SGT_AccumData.y > 0.5) && !isOutOfBounds && !depthDisocclusion && !histCorrupt;

	// Retain high history blend during valid reprojection; let AABB clipping handle disocclusion/ghosting
	float baseBlend = historyUsable ? (_SGT_TAABlend * lerp(0.96, 0.85, motionFactor)) : 0.0;

	float4 rawHistYCoCg = float4(SGT_RGB2YCoCg(rawHist.rgb), rawHist.a);

	if (cb > 1.0)
	{
		uint icb   = (uint)cb;
		int2 px    = (int2)floor(uv * _SGT_CheckerboardOffset.zw);
		int2 ph    = px - (px / icb) * icb;
		bool fresh = all(ph == (int2)_SGT_CheckerboardData.zw);

		// Only clip stale sub-pixels proportionally to motion so different checkerboard phases don't pulse
		float clipStrength = fresh ? smoothstep(0.05, 0.5, motionFactor) : (motionFactor * 0.75);
		float4 histYCoCg   = lerp(rawHistYCoCg, SGT_ClipToAABB(rawHistYCoCg, cMin, cMax, m1), clipStrength);
		float4 clipHistCol = float4(SGT_YCoCg2RGB(histYCoCg.rgb), histYCoCg.a);

		float finalBlend = fresh ? baseBlend : (historyUsable ? lerp(0.99, 0.88, motionFactor) : 0.0);

		outColor = lerp(currCol, clipHistCol, finalBlend);
		outDepth = lerp(currDep, clamp(currFrameHistDep, dMin, dMax), finalBlend);
	}
	else
	{
		// Relax AABB clipping when stationary so accumulated ray-march jitter fully averages out
		float clipStrength = smoothstep(0.05, 0.5, motionFactor);
		float4 histYCoCg   = lerp(rawHistYCoCg, SGT_ClipToAABB(rawHistYCoCg, cMin, cMax, m1), clipStrength);
		float4 clipHistCol = float4(SGT_YCoCg2RGB(histYCoCg.rgb), histYCoCg.a);

		outColor = lerp(currCol, clipHistCol, baseBlend);
		outDepth = lerp(currDep, clamp(currFrameHistDep, dMin, dMax), baseBlend);
	}
}