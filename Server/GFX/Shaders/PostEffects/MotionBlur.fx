//--------------------------------------------------------------------------
//	THIS FILE IS A PRIVATE PROPERTY OF EUCLID LABS STUDIO.
//	THIS SHADER MAY NOT BE USED IN ANY PROJECTS
//	WITHOUT THE EXPLICIT PERMISSION OF THE RIGHTS HOLDER. ANY USE OF THESE FILES
//	IN YOUR PROJECTS REQUIRES PRIOR AGREEMENT WITH THE RIGHTS HOLDER.
//	YOU CAN CONTACT US BY MAILING US ON EUCLIDLABSSTUDIO@GMAIL.COM.
//--------------------------------------------------------------------------

#include "..\Forward\Tools.fx"

#define NUM_SAMPLES 7

uniform float3 CameraPosition;
uniform float4x4 InvViewProj;
uniform float4x4 PrevViewProj;
uniform float Strength = 10.0f;
uniform float Timestep;
uniform float WeaponMask = 0.0f;

DeclareSampler(ColorMap, 0, BLITZ_FILTER_LINEAR, BLITZ_ADDR_CLAMP, BLITZ_ADDR_CLAMP, 0.0, 1);
DeclareSampler(DepthMap, 1, BLITZ_FILTER_POINT, BLITZ_ADDR_CLAMP, BLITZ_ADDR_CLAMP, 0.0, 1);
DeclareSampler(WeaponDepthMap, 2, BLITZ_FILTER_POINT, BLITZ_ADDR_CLAMP, BLITZ_ADDR_CLAMP, 0.0, 1);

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

float4 PS_MotionBlur(PS_INPUT input) : OUTPUT(0)
{
	float weaponDepth = Sample2DLod0(WeaponDepthMap, input.TexCoord).r;
	if (WeaponMask > 0.5f && weaponDepth > 1e-7f && weaponDepth < 1.0f - 1e-7f)
	{
		return Sample2DLod0(ColorMap, input.TexCoord);
	}

	float3 worldPos = GetWorldPosition(input.TexCoord, Sample2DLod0(DepthMap, input.TexCoord).r, InvViewProj);

	float4 currentPos = float4(input.TexCoord.x * 2.0f - 1.0f, -(input.TexCoord.y * 2.0f - 1.0f), 0.0f, 1.0f);
	float4 previousPos = mul(float4(worldPos.xyz, 1.0), PrevViewProj);
	previousPos /= previousPos.w;

	float2 velocity = (currentPos.xy - previousPos.xy) / 200.f * Strength;
	velocity /= Timestep * 20.0;
	
	// Get the initial color at this pixel.
	float4 color = Sample2DLod0(ColorMap, input.TexCoord);
	input.TexCoord += velocity;
	for (int i = 1; i < NUM_SAMPLES; ++i, input.TexCoord += velocity)
	{
	  // Sample the color buffer along the velocity vector.
	  float4 currentColor = Sample2DLod0(ColorMap, input.TexCoord);
	  // Add the current color to our color sum.
	  color += currentColor;
	} // Average all of the samples to get the final blur color.
	float4 finalColor = color / NUM_SAMPLES;

    return finalColor;
}

technique Main
{
	pass p0
	{
		Vertex(VertexProcess);
		Pixel(PS_MotionBlur);
	}
}
