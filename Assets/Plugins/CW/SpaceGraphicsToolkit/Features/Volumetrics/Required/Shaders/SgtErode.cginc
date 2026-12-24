sampler3D _SGT_ErodeTex;
sampler3D _SGT_ErodeNoiseTex;
float4    _SGT_ErodeData;
float     _SGT_ErodeTiling;
float     _SGT_ErodeStrength;

float4 SGT_SampleNoiseLayered(sampler3D tex, float3 p, float lod, float distanceWeight)
{
	float  steps = (1.0f - distanceWeight * distanceWeight) * 5;
	float  i     = floor(steps);
	float  f     = steps - i;
	float3 uv    = p * pow(0.5f, i);

	float4 tex0 = tex3Dlod(_SGT_ErodeTex, float4(uv * 1, lod));
	float4 tex1 = tex3Dlod(_SGT_ErodeTex, float4(uv * 2, lod));
	return lerp(tex1, tex0, f);
}

float3 SGT_Permutate(float3 p, float id)
{
	float2 s, c; sincos(id * float2(2.39996, 4.44288), s, c);
	p.xz = p.xz * c.x + float2(-p.z, p.x) * s.x; 
	p.yz = p.yz * c.y + float2(-p.z, p.y) * s.y; 
	return p;
}

float4 SGT_SampleNoiseStochastic(sampler3D tex, float3 p, float lod)
{
	float phase = tex3Dlod(_SGT_ErodeNoiseTex, float4(p * 0.05, 0)).x * 7.0;
	float id    = floor(phase);
	float w     = smoothstep(0.0, 1.0, frac(phase));
	float4 tex0 = tex3Dlod(tex, float4(SGT_Permutate(p, id    ), lod));
	float4 tex1 = tex3Dlod(tex, float4(SGT_Permutate(p, id + 1), lod));
	
	return lerp(tex0, tex1, w);
}

void SGT_ErodeBase(float3 eyePos, float3 pos, float3 noisePos, inout float density, float4 erodeData, float4 erodeStrength, float erodeOffset, float lod0)
{
	float eyeD       = distance(eyePos, pos);
	float erodeRange = erodeData.z;
	float erodeRecip = erodeData.w;

	if (density > 0.0 && eyeD < erodeRange)
	{
		float distanceWeight = 1.0f - eyeD * erodeRecip;
		float noiseWeight    = saturate(density * 0.5);

		float  lod = lerp(10, lod0, 1 - pow(1 - distanceWeight, 2));
		float4 str = lerp(0, erodeStrength, distanceWeight);

		#if _SGT_ERODE_LAYERED
			float4 noise4 = SGT_SampleNoiseLayered(_SGT_ErodeTex, noisePos, lod, distanceWeight) - (0.5 - erodeOffset);
		#else
			float4 noise4 = SGT_SampleNoiseStochastic(_SGT_ErodeTex, noisePos, lod) - (0.5 - erodeOffset);
		#endif

		float noise1 = dot(noise4, str);

		density += noise1 * distanceWeight * noiseWeight * (1 - noiseWeight);

		density = saturate(density);
	}
}

void SGT_Erode(float3 eyePos, float3 pos, float3 noisePos, inout float density, float4 strength, float offset, float lod0)
{
	#if !_SGT_ERODE_OFF
		SGT_ErodeBase(eyePos, pos, noisePos, density, _SGT_ErodeData, _SGT_ErodeStrength * strength, offset, lod0);
	#endif
}