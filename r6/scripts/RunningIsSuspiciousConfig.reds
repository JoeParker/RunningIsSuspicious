module RunningIsSuspicious.Config

// Adjust the chance (between 0 and 1) that a civilian NPC noticing the player sprinting will activate the effect
public static func civilianActivationChance() -> Float = 0.2;

// Adjust the chance (between 0 and 1) that a police NPC noticing the player sprinting will activate the effect
public static func policeActivationChance() -> Float = 0.8;
