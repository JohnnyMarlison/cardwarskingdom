extends RefCounted
## Explicit, experimental Alpha 0.1.0 combat profile.
## Values are centralized so battle logic, UI, AI and checks share one source.
const RECRUITABLE_TYPES_PER_FACTION := 5
const STRATEGIC_ARMY_CAP := 7
const ACTIVE_BATTLE_SLOTS := 4
const STARTING_HAND_SIZE := 5
const MAX_HAND_SIZE := 7
const STARTING_SUPPORT_FALLBACK := ["SP02", "SP06", "SP01", "SP03", "SP04"]
const STARTING_ACTION_POINTS := 3
const ACTION_POINT_GROWTH := 1
const MAX_ACTION_POINTS := 10
const FREE_INITIAL_DEPLOYMENTS := 1
const BASIC_ATTACKS_PER_UNIT_TURN := 1
const TURN_START_DRAW := 1
const DRAW_AFTER_BASIC_ATTACK := 1
const FLOP_THRESHOLD := 5
