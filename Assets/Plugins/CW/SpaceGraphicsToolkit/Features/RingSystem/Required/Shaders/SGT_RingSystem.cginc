BEGIN_PROPERTIES
	[HideInInspector] _SGT_Color("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_Brightness("", Float) = 0
	[HideInInspector] _SGT_Side("", Float) = 0
	[HideInInspector] _SGT_Density("", Float) = 0
	[HideInInspector] _SGT_Detail("", Float) = 0
	[HideInInspector] _SGT_RingSize("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_RingData("", Vector) = (0,0,0,0)
	[HideInInspector] _SGT_RingMainTex("", 2D) = "white" {}
	[HideInInspector] _SGT_RingThicknessTex("", 2D) = "white" {}
	
	[Header(LIGHTING)]
	[Toggle(_SGT_LIGHTING)] _SGT_Lighting ("	Enable", Float) = 0
	[HDR][Gamma]_SGT_AmbientColor("	Ambient Color", Color) = (0, 0, 0, 0)
END_PROPERTIES

BEGIN_CBUFFER
	float4 _SGT_Color;
	float  _SGT_Brightness;
	float  _SGT_Side;
	float  _SGT_Detail;
	
	sampler2D _SGT_RingMainTex;
	sampler2D _SGT_RingThicknessTex;
	float4    _SGT_RingSize;
	float4    _SGT_RingData;
	
	float4x4 _SGT_World2Object; // Auto
	float4x4 _SGT_Object2World; // Auto
	
	// LIGHTING
	float4 _SGT_AmbientColor;
	float4 _SGT_ScatteringTerms;
	float4 _SGT_ScatteringPower;
END_CBUFFER

BEGIN_DEFINES
	#pragma multi_compile __ CW_COMPRESS_POSITIONS
	#pragma shader_feature_local _SGT_LIGHTING
END_DEFINES

#define __SGT_CUTOFF 0.01

sampler2D _SGT_BlueNoiseTex; // Global
float     _SGT_Frame; // Global
	
float4 SGT_GetRingColor(float3 opos)
{
	float4 result     = float4(0.0f, 0.0f, 0.0f, 0.0f);
	float  distance01 = (length(opos.xz) - _SGT_RingSize.x) / _SGT_RingSize.y;
	
	if (distance01 > 0.0f && distance01 < 1.0f)
	{
		float thickness = _SGT_RingSize.z * (_SGT_RingData.w + _SGT_RingData.z * tex2Dlod(_SGT_RingThicknessTex, float4(distance01, 0.0f, 0.0f, 0.0f)).x);
		
		if (thickness > 0.0f && abs(opos.y) < thickness)
		{
			float4 color = tex2Dlod(_SGT_RingMainTex, float4(distance01, 0.0f, 0.0f, 0.0f));
			
			color.w *= pow(1.0f - saturate(abs(opos.y) / thickness), _SGT_RingData.y);
			
			result = color;
		}
	}
	
	return result;
}

float SGT_DitherFast(float2 screenUV)
{
    float2 R2 = float2(0.7548776662, 0.5698402909);
    float2 p  = screenUV * _ScreenParams.xy + frac(_Time.y * R2) * 256.0;
    return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715))));
}

float SGT_DitherBlue(float2 screenUV)
{
	float2 pixel = floor(screenUV * _ScreenParams.xy);
	float  noise = tex2D(_SGT_BlueNoiseTex, pixel / 64).r;
	return frac(noise + (_SGT_Frame)/sqrt(0.5f));
}

float SGT_DitherIGN(float2 screenUV)
{
	float2 pixel = floor(screenUV * _ScreenParams.xy);
	float2 pos   = pixel + 5.588238f * _SGT_Frame;
	return frac(52.9829189f * frac(0.06711056f * pos.x + 0.00583715f * pos.y));
}

float SGT_GetNearDistance(float3 ray, float3 rayD, float halfThickness)
{
	if (rayD.y == 0.0f)
	{
		return 0.0f;
	}
	
	float t1 = ((-halfThickness) - ray.y) / rayD.y;
	float t2 = (( halfThickness) - ray.y) / rayD.y;

	return max(min(t1, t2), 0.0f);
}

float SGT_GetFarDistance(float3 ray, float3 rayD, float halfThickness)
{
	if (rayD.y == 0.0f)
	{
		return (abs(ray.y) <= halfThickness) ? 1e20f : 0.0f;
	}
	
	float t1 = ((-halfThickness) - ray.y) / rayD.y;
	float t2 = (( halfThickness) - ray.y) / rayD.y;

	return max(max(t1, t2), 0.0f);
}

void SGT_GetCylinderDistances(float3 ray, float3 rayD, float radius, bool isFront, inout float distN, inout float distF)
{
	float a = dot(rayD.xz, rayD.xz);
	
	if (a > 0.0f)
	{
		float b = 2.0f * dot(ray.xz, rayD.xz);
		float c = dot(ray.xz, ray.xz) - radius * radius;
		float d = b * b - 4.0f * a * c;
		
		if (d >= 0.0f)
		{
			float sd = sqrt(d);
			float t0 = (-b - sd) / (2.0f * a);
			float t1 = (-b + sd) / (2.0f * a);
			
			if (isFront == true)
			{
				if (t0 > distN)
				{
					distF = min(distF, t0);
				}
				else if (t1 > distN)
				{
					distN = t1;
				}
			}
			else
			{
				if (t1 > distN)
				{
					distN = t1;
				}
			}
		}
	}
}

float SGT_ScatteringPhase(float angle, float4 terms, float4 strengths)
{
	return dot(pow(max(saturate(angle * sign(terms)), 1e-6f), abs(terms)), strengths);
}

void SSS_Vert(inout SSS_VertexData v)
{
	#if CW_COMPRESS_POSITIONS
		float3 wpos   = SSS_ObjectToWorld(v.position);
		v.extraV2F0.z = distance(_WorldSpaceCameraPos, wpos);
		v.position    = SSS_WorldToObject(SSS_CompressWorld(wpos));
	#endif
}

void SSS_Frag(inout SSS_SurfaceData o, inout SSS_FragmentData d)
{
	float3 wcam = _WorldSpaceCameraPos;
	float3 wdir = -d.worldSpaceViewDir;

	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = wcam + wdir * d.extraV2F0.z;
		d.localSpacePosition = mul(_SGT_World2Object, float4(d.worldSpacePosition, 1.0f)).xyz;
	#else
		wdir = normalize(d.worldSpacePosition - wcam);
	#endif

	float3 ocam = mul(_SGT_World2Object, float4(wcam, 1.0f)).xyz;
	float3 odir = normalize(mul(_SGT_World2Object, float4(wdir, 0.0f)).xyz);
	
	// Find ray near far distances so we don't sample empty space
	float distN = SGT_GetNearDistance(ocam, odir, _SGT_RingSize.z);
	float distF = min(distance(ocam, d.localSpacePosition), SGT_GetFarDistance(ocam, odir, _SGT_RingSize.z));
	
	SGT_GetCylinderDistances(ocam, odir, _SGT_RingSize.x, _SGT_Side == 0, distN, distF);
	
	// Fade out if intersecting scene geometry
	float wled = SSS_GetSceneWorldDistance(d.screenUV, SSS_GetSceneDepth(d.screenUV));

	#if CW_COMPRESS_POSITIONS
		wled = SSS_ElongateDistance(SSS_DecompressWorldDist(wled));
	#endif

	float3 wedp = wcam + wdir * wled;
	float3 oedp = mul(_SGT_World2Object, float4(wedp, 1.0f)).xyz;
	distN = min(distN, distance(ocam, oedp));
	distF = min(distF, distance(ocam, oedp));
	
	// Move camera to ray march start point
	ocam += odir * distN;
	distF = max(distF - distN, 0.0f);
	if (distF > 0.0f)
	{
		ocam.y = clamp(ocam.y, -_SGT_RingSize.z, _SGT_RingSize.z); // Fix the height for super wide & thin rings
	}
	
	// Ray march
	float  stepSize  = max(_SGT_RingSize.z * max(_SGT_Detail, 0.001f), 1e-5f);
	float  dither    = SGT_DitherFast(d.screenUV);
	float4 baseColor = float4(_SGT_Color.xyz, _SGT_Color.w * _SGT_RingData.x);
	float4 totalC    = float4(0, 0, 0, 1);
	float  totalD    = 0.0f;
	float4 totalO    = float4(ocam, 1.0f) * 0.0001f;
	
	for (int r = 0; r < 150 && totalD < distF && totalC.a >= __SGT_CUTOFF; r++)
	{
		float  midLen = min(stepSize, distF - totalD);
		float3 midPos = ocam + odir * (totalD + midLen * dither);
		
		float4 luminance     = baseColor * SGT_GetRingColor(midPos);
		float  transmittance = exp(-luminance.w * midLen);
		
		totalO += float4(midPos, 1.0f) * (1.0f - transmittance) * totalC.a;
		
		totalC.rgb += luminance.xyz * (1.0f - transmittance) * totalC.a;
		totalC.a   *= transmittance;
		
		totalD += stepSize; stepSize *= 1.1f;
	}
	
	totalC.a = saturate((totalC.a - __SGT_CUTOFF) / (1.0f - __SGT_CUTOFF));
	
	float3 totalW = mul(_SGT_Object2World, totalO / totalO.w).xyz;
	
	float  alpha      = 1.0f - totalC.w;
	float3 straightC  = (alpha > 1e-6f) ? (totalC.xyz * _SGT_Brightness / alpha) : float3(0.0f, 0.0f, 0.0f);
	float4 finalColor = float4(straightC, alpha);
	
	#if __SGT_LIGHTANDSHADOW
		#if _SGT_LIGHTING
			float3 main = finalColor.rgb;
			
			float3 lighting   = 0.0f;
			float3 scattering = 0.0f;
			
			finalColor.rgb *= _SGT_AmbientColor.xyz;
			
			for (int i = 0; i < _SGT_LightCount; i++)
			{
				float theta = dot(-wdir, _SGT_LightDirection[i].xyz) * 0.5f + 0.5f;
				
				lighting += theta * main * _SGT_LightColor[i].rgb;
				
				float3 worldViewDir  = normalize(totalW - wcam);
				float3 worldLightDir = normalize(_SGT_LightPosition[i].xyz - wcam);
				float  angle         = dot(worldViewDir, worldLightDir);
				float  phase         = SGT_ScatteringPhase(angle, _SGT_ScatteringTerms, _SGT_ScatteringPower);
				
				scattering += main * _SGT_LightColor[i].rgb * phase;
			}
			
			lighting += scattering * (1.0f - finalColor.a);
			
			finalColor.rgb += lighting * SGT_ShadowColor(totalW).rgb;
		#else
			#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
				finalColor.xyz *= GetCurrentExposureMultiplier();
			#endif
		#endif
	#endif
	
	o.Albedo = finalColor.xyz * finalColor.w;
	o.Alpha  = finalColor.w;
	
	#if _SSS_HDRP
		o.Emission = o.Albedo;
		o.Albedo   = 0.0;
	#endif
}