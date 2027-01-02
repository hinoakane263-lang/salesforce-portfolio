trigger AccountDuplicateTrigger on Account (before insert, before update) {
    if (Trigger.isInsert) {
        AccountDuplicateHandler.checkAccounts(Trigger.new);
    }
    if (Trigger.isUpdate) {
        AccountDuplicateHandler.checkAccountsOnUpdate(Trigger.new, Trigger.oldMap);
    }
}
