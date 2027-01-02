trigger OpportunityDuplicateTrigger on Opportunity (before insert, before update) {
    if (Trigger.isInsert) {
        OpportunityDuplicateHandler.checkOpportunities(Trigger.new);
    } else if (Trigger.isUpdate) {
        OpportunityDuplicateHandler.checkOpportunitiesOnUpdate(
            Trigger.new,
            Trigger.oldMap
        );
    }
}
