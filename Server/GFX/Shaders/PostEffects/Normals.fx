//--------------------------------------------------------------------------
//	THIS FILE IS A PRIVATE PROPERTY OF EUCLID LABS STUDIO.
//	THIS SHADER MAY NOT BE USED IN ANY PROJECTS
//	WITHOUT THE EXPLICIT PERMISSION OF THE RIGHTS HOLDER. ANY USE OF THESE FILES
//	IN YOUR PROJECTS REQUIRES PRIOR AGREEMENT WITH THE RIGHTS HOLDER.
//	YOU CAN CONTACT US BY MAILING US ON EUCLIDLABSSTUDIO@GMAIL.COM.
//--------------------------------------------------------------------------

#include "..\Forward\Tools.fx"

uniform float4x4 InvViewProj;
uniform float3 CameraPosition;

DeclareSampler(DepthMap, 1, BLITZ_FILTER_POINT, BLITZ_ADDR_CLAMP, BLITZ_ADDR_CLAMP, 0.0, 1);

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

inline float3 GetPosition(in float2 uv)
{
	return GetWorldPosition(uv, Sample2D(DepthMap, uv).r, InvViewProj);
}

inline float3 GetNormal(float2 uv)
{
    float2 TexelSize = 1.0 / ScreenSize;
    float2 uvMin = TexelSize * 0.5;
    float2 uvMax = 1.0 - uvMin;

    bool edgeL = uv.x - TexelSize.x < 0.0;
    bool edgeR = uv.x + TexelSize.x > 1.0;
    bool edgeD = uv.y - TexelSize.y < 0.0;
    bool edgeU = uv.y + TexelSize.y > 1.0;

    float3 pC = GetPosition(uv);

    float2 uvL = clamp(uv + float2(-TexelSize.x, 0), uvMin, uvMax);
    float2 uvR = clamp(uv + float2( TexelSize.x, 0), uvMin, uvMax);
    float2 uvD = clamp(uv + float2(0, -TexelSize.y), uvMin, uvMax);
    float2 uvU = clamp(uv + float2(0,  TexelSize.y), uvMin, uvMax);

    float sL = Sample2D(DepthMap, uvL).r;
    float sR = Sample2D(DepthMap, uvR).r;
    float sD = Sample2D(DepthMap, uvD).r;
    float sU = Sample2D(DepthMap, uvU).r;

    bool skyL = IsSkyDepth(sL) > 0.5;
    bool skyR = IsSkyDepth(sR) > 0.5;
    bool skyD = IsSkyDepth(sD) > 0.5;
    bool skyU = IsSkyDepth(sU) > 0.5;

    float3 pL = skyL ? pC : GetWorldPosition(uvL, sL, InvViewProj);
    float3 pR = skyR ? pC : GetWorldPosition(uvR, sR, InvViewProj);
    float3 pD = skyD ? pC : GetWorldPosition(uvD, sD, InvViewProj);
    float3 pU = skyU ? pC : GetWorldPosition(uvU, sU, InvViewProj);

    float dC = length(pC - CameraPosition);
    float dL = length(pL - CameraPosition);
    float dR = length(pR - CameraPosition);
    float dD = length(pD - CameraPosition);
    float dU = length(pU - CameraPosition);

    float diffL = (skyL || edgeL) ? 1e30 : abs(dL - dC);
    float diffR = (skyR || edgeR) ? 1e30 : abs(dR - dC);
    float diffD = (skyD || edgeD) ? 1e30 : abs(dD - dC);
    float diffU = (skyU || edgeU) ? 1e30 : abs(dU - dC);

    float3 dx = diffL < diffR ? pC - pL : pR - pC;
    float3 dy = diffD < diffU ? pC - pD : pU - pC;

    float3 n = cross(dx, dy);
    float3 nDeriv = cross(ddx(pC), ddy(pC));
    float l = length(n);

    if (l < 1e-8)
    {
        n = nDeriv;
        l = length(n);
    }

    if (l < 1e-8) return normalize(CameraPosition - pC);

    n /= l;

    return dot(n, CameraPosition - pC) < 0.0 ? -n : n;
}

float4 NormalsProcess(PS_INPUT input) : OUTPUT(0)
{
	return float4(GetNormal(input.TexCoord) * 0.5 + 0.5, 1.0);
}

technique Normals
{
	pass p0
	{
		Vertex(VertexProcess);
		Pixel(NormalsProcess);
	}
}
