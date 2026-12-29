//--------------------------------------------------------------------------
//	THIS FILE IS A PRIVATE PROPERTY OF EUCLID LABS STUDIO.
//	THIS SHADER MAY NOT BE USED IN ANY PROJECTS
//	WITHOUT THE EXPLICIT PERMISSION OF THE RIGHTS HOLDER. ANY USE OF THESE FILES
//	IN YOUR PROJECTS REQUIRES PRIOR AGREEMENT WITH THE RIGHTS HOLDER.
//	YOU CAN CONTACT US BY MAILING US ON EUCLIDLABSSTUDIO@GMAIL.COM.
//--------------------------------------------------------------------------

#include "..\Forward\Tools.fx"

uniform float4x4 WeaponInvViewProj;
uniform float4x4 SceneViewProj;

DeclareSampler(WeaponDepthMap, 0, BLITZ_FILTER_POINT, BLITZ_ADDR_CLAMP, BLITZ_ADDR_CLAMP, 0.0, 1);

struct PS_INPUT
{
	float4 Pos 				: OUT_POSITION;
	float2 TexCoord 		: TEXCOORD0;
};

PS_INPUT VertexProcess(VS_INPUT input)
{
	PS_INPUT output;
	output.Pos = mul(input.Pos, ViewProj);
	output.TexCoord = GetScreenTexCoords(output.Pos) + halfPixel;
	return output;
}

#ifdef D3D11
struct PS_OUTPUT
{
	float Depth : SV_Depth;
};
#else
struct PS_OUTPUT
{
	float Depth : DEPTH;
};
#endif

PS_OUTPUT ResolveProcess(PS_INPUT input)
{
	PS_OUTPUT output;

	float weaponDepth = Sample2DLod0(WeaponDepthMap, input.TexCoord).r;
	if (weaponDepth <= 1e-7 || weaponDepth >= 1.0 - 1e-7)
	{
		discard;
	}

	float4 weaponWorld = GetWorldPositionW(input.TexCoord, weaponDepth, WeaponInvViewProj);
	float4 sceneClip = mul(float4(weaponWorld.xyz, 1.0), SceneViewProj);
	float sceneDepth = sceneClip.z / max(sceneClip.w, 1e-6);
	output.Depth = clamp(sceneDepth, 1e-5, 1.0 - 1e-4);
	return output;
}

#ifdef D3D11
BlendState NoColorWrite
{
	BlendEnable[0] = FALSE;
	RenderTargetWriteMask[0] = 0;
};

DepthStencilState ResolveDepth
{
	DepthEnable = TRUE;
	DepthWriteMask = ALL;
	DepthFunc = ALWAYS;
	StencilEnable = FALSE;
};
#endif

technique Resolve
{
	pass Main
	{
		Vertex(VertexProcess);
		Pixel(ResolveProcess);

		#ifdef D3D11
			SetBlendState(NoColorWrite, float4(0.0f, 0.0f, 0.0f, 0.0f), 0xFFFFFFFF);
			SetDepthStencilState(ResolveDepth, 0);
		#else
			ColorWriteEnable = 0;
			ZEnable = true;
			ZWriteEnable = true;
			ZFunc = Always;
		#endif
	}
}
