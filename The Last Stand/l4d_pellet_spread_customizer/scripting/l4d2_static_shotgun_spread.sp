#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <l4d_pellet_spread_customizer>

// You can use the visualise_impacts.smx plugin to test the resulting spread.
// It will render small purple boxes where the server-side pellets land.

ConVar g_hCvarRing1Bullets = null;
ConVar g_hCvarRing1Factor = null;
ConVar g_hCvarRing2Factor = null;
ConVar g_hCvarRing1Angle = null;
ConVar g_hCvarRing2Angle = null;
ConVar g_hCvarCenterPellet = null;

public Plugin myinfo =
{
	name = "L4D2 Static Shotgun Spread",
	author = "Jahze, Visor, A1m`, Rena, Forgetest",
	version = "2.1",
	description = "Apply circular pattern to shotgun spreads",
	url = "https://github.com/Target5150/MoYu_Server_Stupid_Plugins"
};

public void OnPluginStart()
{
	g_hCvarRing1Bullets = CreateConVar("sgspread_ring1_bullets", "3", "Number of bullets for the first ring, the remaining bullets will be in the second ring.");
	g_hCvarRing1Factor = CreateConVar("sgspread_ring1_factor", "2", "Determines how far or closer the bullets will be from the center for the first ring.");
	g_hCvarRing2Factor = CreateConVar("sgspread_ring2_factor", "1", "Second (outer) ring radius divisor: 1 = full spread, 1.428571 = 70% of it.", _, true, 0.1);
	g_hCvarRing1Angle = CreateConVar("sgspread_ring1_angle", "0", "Angle of the first ring's first pellet, degrees: 0 left, 90 down, 180 right, 270 up.");
	g_hCvarRing2Angle = CreateConVar("sgspread_ring2_angle", "0", "Angle of the second ring's first pellet, degrees: 0 left, 90 down, 180 right, 270 up.");
	g_hCvarCenterPellet = CreateConVar("sgspread_center_pellet", "1", "Center pellet: 0 - off, 1 - on.", _, true, 0.0, true, 1.0);
}

public Action L4D_OnPelletFirstBullet(int weapon)
{
	return g_hCvarCenterPellet.BoolValue ? Plugin_Continue : Plugin_Handled;
}

public Action L4D_OnPelletSpread(int weapon, float &spread, int nPellet, int nMaxPellets)
{
	if (nPellet <= g_hCvarRing1Bullets.IntValue)
	{
		spread = spread / g_hCvarRing1Factor.FloatValue;
	}
	else
	{
		spread = spread / g_hCvarRing2Factor.FloatValue;
	}

	return Plugin_Changed;
}

public Action L4D_OnPelletSpreadDir(int weapon, float &angle, int nPellet, int nMaxPellets)
{
	int numSlices = 0;
	float offset = 0.0;
	if (nPellet <= g_hCvarRing1Bullets.IntValue)
	{
		numSlices = g_hCvarRing1Bullets.IntValue;
		offset = g_hCvarRing1Angle.FloatValue;
	}
	else
	{
		numSlices = nMaxPellets - g_hCvarRing1Bullets.IntValue;
		offset = g_hCvarRing2Angle.FloatValue;
	}

	// full-circle angle in [0, 360), handed back halved (the game doubles it)
	float full = offset + 360.0 / numSlices * ((nPellet - 1) % numSlices);
	full -= 360.0 * RoundToFloor(full / 360.0);
	angle = full * 0.5;
	return Plugin_Changed;
}