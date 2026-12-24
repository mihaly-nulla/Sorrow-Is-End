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