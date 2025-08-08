// Triplanar.hlsl - Convertido para Universal Render Pipeline

// Amostragem triplanar para uma textura de cor/dados
float4 triplanar(float3 vertPos, float3 normal, float scale, TEXTURE2D( tex), SAMPLER(sampler_tex)) {

	// Calculate triplanar coordinates
	float2 uvX = vertPos.zy * scale;
	float2 uvY = vertPos.xz * scale;
	float2 uvZ = vertPos.xy * scale;

		// Amostragem com a macro da URP
	float4 colX = SAMPLE_TEXTURE2D(tex, sampler_tex, uvX);
	float4 colY = SAMPLE_TEXTURE2D(tex, sampler_tex, uvY);
	float4 colZ = SAMPLE_TEXTURE2D(tex, sampler_tex, uvZ);
	
	half3 blendWeight = normal * normal; // <--- MUDANÇA PARA 'half3'
	blendWeight /= dot(blendWeight, 1);

	return colX * blendWeight.x + colY * blendWeight.y + colZ * blendWeight.z;
}

// Versão com offset
float4 triplanarOffset(float3 vertPos, float3 normal, float3 scale, float2 offset, TEXTURE2D( tex), SAMPLER(sampler_tex)) {
	float3 scaledPos = vertPos / scale;
	float4 colX = SAMPLE_TEXTURE2D(tex, sampler_tex, scaledPos.zy + offset);
	float4 colY = SAMPLE_TEXTURE2D(tex, sampler_tex, scaledPos.xz + offset);
	float4 colZ = SAMPLE_TEXTURE2D(tex, sampler_tex, scaledPos.xy + offset);
	
	float3 blendWeight = normal * normal;
	blendWeight /= dot(blendWeight, 1);

	return colX * blendWeight.x + colY * blendWeight.y + colZ * blendWeight.z;
}

// Lógica matemática inalterada
float3 ObjectToTangentVector(float4 tangent, float3 normal, float3 objectSpaceVector)
{
    float3 normalizedTangent = normalize(tangent.xyz);
    float3 binormal = cross(normal, normalizedTangent) * tangent.w;
    float3x3 rot = float3x3(normalizedTangent, binormal, normal);
    return mul(rot, objectSpaceVector);
}

/*float3 blend_rnm(float3 n1, float3 n2)
{
    n1.z += 1;
    n2.xy = -n2.xy;
    return n1 * dot(n1, n2) / n1.z - n2;
}*/

half3 blend_rnm(half3 n1, half3 n2)
{
    n1.z += 1;
    n2.xy = -n2.xy;
    return n1 * dot(n1, n2) / n1.z - n2;
}

// Amostragem triplanar para Normal Maps
half3 triplanarNormal(float3 vertPos, float3 normal, float scale, float2 offset, TEXTURE2D( normalMap), SAMPLER(sampler_normalMap)) {
	half3 absNormal = abs(normal);

	half3 blendWeight = saturate(pow(normal, 4));
	blendWeight /= dot(blendWeight, 1);

	float2 uvX = vertPos.zy * scale + offset;
	float2 uvY = vertPos.xz * scale + offset;
	float2 uvZ = vertPos.xy * scale + offset;

	// UnpackNormal agora usa a macro SAMPLE_TEXTURE2D
	half3 tangentNormalX = UnpackNormal(SAMPLE_TEXTURE2D(normalMap, sampler_normalMap, uvX));
	half3 tangentNormalY = UnpackNormal(SAMPLE_TEXTURE2D(normalMap, sampler_normalMap, uvY));
	half3 tangentNormalZ = UnpackNormal(SAMPLE_TEXTURE2D(normalMap, sampler_normalMap, uvZ));

	// Lógica de blend (inalterada)
	tangentNormalX = blend_rnm(half3(normal.zy, absNormal.x), tangentNormalX);
	tangentNormalY = blend_rnm(half3(normal.xz, absNormal.y), tangentNormalY);
	tangentNormalZ = blend_rnm(half3(normal.xy, absNormal.z), tangentNormalZ);

	float3 axisSign = sign(normal);
	tangentNormalX.z *= axisSign.x;
	tangentNormalY.z *= axisSign.y;
	tangentNormalZ.z *= axisSign.z;

	half3 outputNormal = normalize(
			tangentNormalX.zyx * blendWeight.x +
			tangentNormalY.xzy * blendWeight.y +
			tangentNormalZ.xyz * blendWeight.z
	);

	return outputNormal;
}

half3 triplanarNormalTangentSpace(float3 vertPos, float3 normal, float scale, float4 tangent, TEXTURE2D( normalMap), SAMPLER(sampler_normalMap)) {
	half3 textureNormal = triplanarNormal(vertPos, normal, scale, 0, normalMap, sampler_normalMap);
	// Convertendo a normal do espaço do objeto para o espaço tangente
	return ObjectToTangentVector(tangent, normal, textureNormal);
}


