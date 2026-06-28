import RunningIsSuspicious.Config.*

@wrapMethod(ReactionManagerComponent)
protected cb func OnPlayerProximityStartEvent(evt: ref<PlayerProximityStartEvent>) -> Bool {
    let target: ref<GameObject> = this.GetPlayerSystem().GetLocalPlayerControlledGameObject();
    let isDriving: Bool = VehicleComponent.IsMountedToVehicle(target.GetGame(), target);
    let owner = this.GetOwner();
    let ownerPuppet = owner as ScriptedPuppet;
    let game = owner.GetGame();
    let player = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;

    if GameInstance.GetWorkspotSystem(owner.GetGame()).IsActorInWorkspot(owner) {
      if StatusEffectSystem.ObjectHasStatusEffectWithTag(owner, n"Braindance") || StatusEffectSystem.ObjectHasStatusEffectWithTag(owner, n"Sleep") {
        // NPC is sleeping or in braindance, skip
        return wrappedMethod(evt);
      };
    };

    if player.IsInCombat() {
      // Player is in combat, skip (sprinting should not be punished)
      return wrappedMethod(evt);
    };

    if !isDriving && this.IsTargetInFront(target, 90, false)  {
      let locomotionState = PlayerPuppet.GetCurrentLocomotionState(player);

      // Check player is sprinting
      if Equals(locomotionState, gamePSMLocomotionStates.Sprint) {
        let random: Float = RandRangeF(0.00, 1.00);
        
        if ownerPuppet.IsCharacterPolice() {
          // Spotted by police
          if random <= policeActivationChance() {
            EscalateHeatLevel(owner, target, true);
          }
        } else if this.m_inCrowd {
          // Spotted by civilian
          if random <= civilianActivationChance() {
            EscalateHeatLevel(owner, target, false);

            // Stress NPC if not police
            let triggerAIEvent = new StimuliEvent();
            triggerAIEvent.SetStimType(gamedataStimType.Invalid);
            triggerAIEvent.name = n"triggerReaction";
            NPCPuppet.ChangeHighLevelState(owner, gamedataNPCHighLevelState.Fear);
            this.DeactiveLookAt();
            this.ResetFacial(0.00);
            this.TriggerFearFacial(3);

            AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(owner, this.GetRandomFearLocomotionAnimWrapper(3), 1.00);
            let crowdMemberComponent = this.GetOwnerPuppet().GetCrowdMemberComponent();
            crowdMemberComponent.SetThreatLastKnownPosition(this.GetPlayerSystem().GetLocalPlayerMainGameObject().GetWorldPosition());
            crowdMemberComponent.AllowWorkspotsUsage(false);

            owner.QueueEvent(triggerAIEvent);
            this.ClearPendingReaction();
          };
        };
      };
    };

  return wrappedMethod(evt);
}

// Increase heat level (police begin searching)
private static func EscalateHeatLevel(owner: ref<GameObject>, playerTarget: ref<GameObject>, isPolice: Bool) -> Void {
  let preventionSystem = GameInstance.GetScriptableSystemsContainer(playerTarget.GetGame()).Get(n"PreventionSystem") as PreventionSystem;
  if !preventionSystem.CanPreventionReactToInput() {
    return;
  };
  if !preventionSystem.IsChasingPlayer() {
    preventionSystem.HeatPipeline("CrimeWitness");
  } else {
    preventionSystem.UpdateStarState();
  };
  preventionSystem.SetLastKnownPlayerPosition(playerTarget.GetWorldPosition());

  if !isPolice {
    preventionSystem.m_canSpawnFallbackEarly = false;
    preventionSystem.m_policeKnowsPlayerLocation = false;
  };
}
