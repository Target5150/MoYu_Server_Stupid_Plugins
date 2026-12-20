/**
 * 
 * 在右键挠人時
 * CTerrorGameMovement::PlayerMove 检测到你正在挠人就取消了左右移动输入
 * 
 * if ( !v77 && CBaseEntity::GetTeamNumber(*(this + 523)) == 3 ) // 使用MemoryPatch略過檢查CBaseEntity::GetTeamNumber(*(this + 523)) == 3, 跳出if區塊
 * {
 *     ActiveCSWeapon = CCSPlayer::GetActiveCSWeapon(*(this + 523));
 *     if ( ActiveCSWeapon )
 *     {
 *       if ( (*(*ActiveCSWeapon + 1452))(ActiveCSWeapon) )// CTerrorWeapon::IsAttacking
 *       {
 *         v38 = *(this + 523);
 *         if ( CBaseEntity::GetTeamNumber(v38) != 3 || (*(*v38 + 1264))(v38) != 5 )
 *         {
 *           *(*(this + 2) + 9) &= ~4u;
 *           *(*(this + 2) + 12) = 0;
 *         }
 *       }
 *     }
 *   }
 * }
 * 
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
//#include <dhooks>
#include <sourcescramble>
#include <safeproxy>  //https://github.com/Mikusch/safeproxy/releases

#define PLUGIN_VERSION "2.3"

public Plugin myinfo =
{
	name = "[L4D] No M2 Movement Block",
	author = "Forgetest, Harry",
	description = "Enable free movement on SI when M2-ing.",
	version = PLUGIN_VERSION,
	url = "https://github.com/Target5150/MoYu_Server_Stupid_Plugins"
}

#define GAMEDATA_FILE "l4d_no_m2_movement_block"

//int CTerrorGameMovement_m_pPlayer;

//float g_flNextM2Time[MAXPLAYERS+1];

ConVar g_cvAllow;
bool g_bAllow;

MemoryPatch g_hPatch;

public void OnPluginStart()
{
	Handle conf = LoadGameConfigFile(GAMEDATA_FILE);
	if (!conf) SetFailState("Missing gamedata \""...GAMEDATA_FILE..."\"");
	
	/*CTerrorGameMovement_m_pPlayer = GameConfGetOffset(conf, "CTerrorGameMovement::m_pPlayer");
	if (CTerrorGameMovement_m_pPlayer == -1) SetFailState("Missing offset \"CTerrorGameMovement::m_pPlayer\"");
	
	Handle hDetour = DHookCreateFromConf(conf, "CTerrorGameMovement::PlayerMove");
	if (!hDetour) SetFailState("Missing detour setting \"CTerrorGameMovement::PlayerMove\"");
	
	if (!DHookEnableDetour(hDetour, false, OnPlayerMove_Pre))
		SetFailState("Failed to pre-detour \"CTerrorGameMovement::PlayerMove\"");
	
	if (!DHookEnableDetour(hDetour, true, OnPlayerMove_Post))
		SetFailState("Failed to post-detour \"CTerrorGameMovement::PlayerMove\"");
		
	hDetour = DHookCreateFromConf(conf, "CTerrorWeapon::IsAttacking");
	if (!hDetour) SetFailState("Missing detour setting \"CTerrorWeapon::IsAttacking\"");
	
	if (!DHookEnableDetour(hDetour, false, OnIsAttacking_Pre))
		SetFailState("Failed to pre-detour \"CTerrorWeapon::IsAttacking\"");*/

	g_hPatch = MemoryPatch.CreateFromConf(conf, "CTerrorGameMovement_PlayerMove");
	if (g_hPatch == null || !g_hPatch.Validate())
		SetFailState("Failed to create or validate patch \"CTerrorGameMovement_PlayerMove\"");
	
	delete conf;
	
	CreateConVar("l4d_no_m2_movement_block_version", PLUGIN_VERSION, "No M2 Movement Block Version", FCVAR_DONTRECORD|FCVAR_NOTIFY|FCVAR_REPLICATED|FCVAR_SPONLY);
	g_cvAllow = CreateConVar("l4d_no_m2_movement_block_enable", "1", "Plugin enable or not.", FCVAR_SPONLY|FCVAR_NOTIFY, true, 0.0, true, 1.0);
	
	GetCvars();
	g_cvAllow.AddChangeHook(ConVarChanged_Cvars);

	ApplyPatch(g_bAllow);
}

void ConVarChanged_Cvars(ConVar hCvar, const char[] sOldVal, const char[] sNewVal)
{
	GetCvars();

	ApplyPatch(g_bAllow);
}

void GetCvars()
{
    g_bAllow = g_cvAllow.BoolValue;
}

void ApplyPatch(bool patch)
{
	static bool patched = false;
	if (patch && !patched)
	{
		if (!g_hPatch.Enable())
		{
			SetFailState("Failed to enable patch \"CTerrorGameMovement_PlayerMove\"");
		}
		
		patched = true;
	}
	else if (!patch && patched)
	{
		g_hPatch.Disable();

		patched = false;
	}
}

public void OnEntityCreated(int entity, const char[] classname)
{
	if (!IsValidEntityIndex(entity))
		return;

	switch (classname[0])
	{
		case 'w':
		{
			if(strcmp(classname, "weapon_smoker_claw", false) == 0)
			{
				//data table沒有m_attackTimer
				//(safeproxy改法)改成m_attackTimer.m_timestamp
				//SafeProxy_SetPropFloatCallback(entity, "m_attackTimer.m_timestamp", OnSendAttackTimer_m_timestamp, _, 0);

				// 永久生效直到實體消失
				SafeProxy_SetPropFloat(entity, "m_attackTimer.m_timestamp", 0.0);
			}
			else if(strcmp(classname, "weapon_boomer_claw", false) == 0)
			{
				//SafeProxy_SetPropFloatCallback(entity, "m_attackTimer.m_timestamp", OnSendAttackTimer_m_timestamp, _, 0);

				SafeProxy_SetPropFloat(entity, "m_attackTimer.m_timestamp", 0.0);
			}
			else if(strcmp(classname, "weapon_hunter_claw", false) == 0)
			{
				//SafeProxy_SetPropFloatCallback(entity, "m_attackTimer.m_timestamp", OnSendAttackTimer_m_timestamp, _, 0);

				SafeProxy_SetPropFloat(entity, "m_attackTimer.m_timestamp", 0.0);
			}
		}
	}
}

/*bool bInsideCall[MAXPLAYERS+1] = {false, ...};
MRESReturn OnPlayerMove_Pre(Address pThis)
{
	if (!g_bAllow) return MRES_Ignored;
	
	int client = L4D_GetSIFromAddress(CTerrorGameMovement_GetPlayer(pThis));
	if (client == -1)
		return MRES_Ignored;
	
	if (
		!IsPlayerAlive(client)
		|| GetEntProp(client, Prop_Send, "m_zombieClass") == 5
		//|| GetEntProp(client, Prop_Send, "m_isGhost", 1)
		)
	{
		if (g_flNextM2Time[client] != 0.0)
			g_flNextM2Time[client] = 0.0;
		
		return MRES_Ignored;
	}
	
	int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	if (weapon == -1)
		return MRES_Ignored;
	
	float flM2Time = GetEntPropFloat(weapon, Prop_Send, "m_attackTimer", 1);
	if (flM2Time == -0.5) // Aimless M2 has 0.5s cooldown in return
	{
		g_flNextM2Time[client] += flM2Time;
	}
	else if (flM2Time > GetGameTime()) // M2-ing
	{
		g_flNextM2Time[client] = flM2Time;
	}
	else if (flM2Time != 0.0) // M2-ed state
	{
		return MRES_Ignored;
	}
	
	if (g_flNextM2Time[client] != 0.0)
	{
		if (GetGameTime() > g_flNextM2Time[client]) // m2 idle
		{
			// Restore value to prevent infinite loop
			SetEntPropFloat(weapon, Prop_Send, "m_attackTimer", g_flNextM2Time[client], 1);
			g_flNextM2Time[client] = 0.0;
			return MRES_Ignored;
		}
	}
	
	// Trick the client into thinking not performing M2
	// perhaps use safeproxy ?: https://github.com/Mikusch/safeproxy/releases
	SetEntPropFloat(weapon, Prop_Send, "m_attackTimer", 0.0, 1);
	
	// while we have to tell other function client is attacking
	//bInsideCall[client] = true;
	
	return MRES_Ignored;
}*/

/*MRESReturn OnPlayerMove_Post(Address pThis)
{
	int client = L4D_GetSIFromAddress(CTerrorGameMovement_GetPlayer(pThis));
	if (client != -1 && bInsideCall[client])
		bInsideCall[client] = false;
	
	return MRES_Ignored;
}

MRESReturn OnIsAttacking_Pre(int weapon, Handle hReturn)
{
	if (GetEntPropFloat(weapon, Prop_Send, "m_attackTimer", 1) != 0.0)
		return MRES_Ignored;
	
	int owner = GetEntPropEnt(weapon, Prop_Send, "m_hOwner");
	if (owner == -1)
		return MRES_Ignored;
	
	DHookSetReturn(hReturn, view_as<int>(!bInsideCall[owner]));
	return MRES_Supercede;
}

Address CTerrorGameMovement_GetPlayer(Address pTerrorGameMovement)
{
	return view_as<Address>(LoadFromAddress(pTerrorGameMovement + view_as<Address>(CTerrorGameMovement_m_pPlayer), NumberType_Int32));
}

// Thanks "L4D_GetClientFromAddress" from left4dhooks
int L4D_GetSIFromAddress(Address addy)
{
	if (addy != Address_Null)
	{
		for (int i = 1; i <= MaxClients; ++i)
		{
			if (IsClientInGame(i) && !IsFakeClient(i) && GetClientTeam(i) == 3)
			{
				if (GetEntityAddress(i) == addy) return i;
			}
		}
	}
	return -1;
}
*/

// SendProxy ----

//繼續傳送直到實體消失
//entity: 實體, client: 接收者
//Action OnSendAttackTimer_m_timestamp(int entity, const char[] prop, float &value, int client, int element)
//{
//	PrintToChatAll("%N-%d-%.2f", client, entity, value);
//	value = 0.0;
//	return Plugin_Changed;
//}

// Others ----

bool IsValidEntityIndex(int entity)
{
    return (MaxClients+1 <= entity <= GetMaxEntities());
}
