BEGIN_PROPERTIES
	[Toggle(_SGT_DEPTH_CLIP)] _SGT_DepthClip("Depth Clip", Float) = 0
END_PROPERTIES

BEGIN_DEFINES
	#pragma multi_compile __ CW_COMPRESS_POSITIONS
	#pragma shader_feature_local _SGT_DEPTH_CLIP
END_DEFINES

#pragma instancing_options procedural:SetupInstancing
#if _SSS_PASS_SHADOWCASTER || _SSS_PASS_META
	#pragma multi_compile_instancing
#endif

float4x4  _SGT_LocalToWorld;
float4x4  _SGT_WorldToLocal;
float     _SGT_DepthFade;
float4    _SGT_OldViewportRect;
sampler2D _SGT_ColorMap;
sampler2D _SGT_DepthMap;

float4x4 _SGT_ObjectToWorld;
float4x4 _SGT_WorldToObject;

void SetupInstancing()
{
	#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
		#ifdef unity_ObjectToWorld
			#undef unity_ObjectToWorld
		#endif

		#ifdef unity_WorldToObject
			#undef unity_WorldToObject
		#endif
		
		unity_ObjectToWorld = _SGT_ObjectToWorld;
		unity_WorldToObject = _SGT_WorldToObject;
	#endif
}

float GetWorldSceneDepth(float2 screenUV)
{
	#if CW_COMPRESS_POSITIONS
		return SSS_DecompressWorldDist(SSS_GetSceneWorldDistance(screenUV, SSS_GetSceneDepth(screenUV)));
	#else
		return SSS_GetSceneWorldDistance(screenUV, SSS_GetSceneDepth(screenUV));
	#endif
}

void SSS_Vert(inout SSS_VertexData v)
{
	#if CW_COMPRESS_POSITIONS
		float3 wpos = SSS_ObjectToWorld(v.position);
		v.extraV2F0.z = distance(_WorldSpaceCameraPos, wpos);
		wpos = SSS_CompressWorld(wpos);
		v.position = SSS_WorldToObject(wpos);
	#endif
}

void SSS_Frag(inout SSS_SurfaceData s, inout SSS_FragmentData d)
{
	#if CW_COMPRESS_POSITIONS
		d.worldSpacePosition = _WorldSpaceCameraPos - d.worldSpaceViewDir * d.extraV2F0.z;
	#endif
	
	float2 rectSpan = max(_SGT_OldViewportRect.zw - _SGT_OldViewportRect.xy, 0.00001);
	float2 quadUV   = saturate((d.screenUV - _SGT_OldViewportRect.xy) / rectSpan);
	float4 color    = tex2Dlod(_SGT_ColorMap, float4(quadUV, 0, 0));

	s.Albedo = color.xyz;
	s.Alpha  = color.a;
	
	#if _SGT_DEPTH_CLIP
		float depth      = tex2Dlod(_SGT_DepthMap, float4(quadUV, 0, 0)).x;
		float sceneDepth = GetWorldSceneDepth(d.screenUV);
		float depthDiff  = sceneDepth - depth;
		float fade       = smoothstep(0.0, _SGT_DepthFade, depthDiff);
	
		s.Alpha *= fade;
	#endif

	#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
		s.Albedo *= 25000.0;
		s.Albedo *= GetCurrentExposureMultiplier();
	#endif
}