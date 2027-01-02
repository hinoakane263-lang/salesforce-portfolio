public without sharing class OpportunityDuplicateHandler {
    public static void checkOpportunities(List<Opportunity> records) {
        List<Opportunity> candidates = new List<Opportunity>();
        Set<Id> accountIds = new Set<Id>();
        Set<String> names = new Set<String>();

        for (Opportunity record : records) {
            if (record.AccountId == null || String.isBlank(record.Name)) {
                continue;
            }
            candidates.add(record);
            accountIds.add(record.AccountId);
            names.add(record.Name);
        }
        if (candidates.isEmpty()) {
            return;
        }

        Set<Id> excludeIds = new Set<Id>();
        for (Opportunity candidate : candidates) {
            if (candidate.Id != null) {
                excludeIds.add(candidate.Id);
            }
        }

        // 作成者の共有設定で参照できない既存レコードも、重複チェックの対象にするためシステムモードで照合する。
        List<Opportunity> existingRecords = [
            SELECT AccountId, Name
            FROM Opportunity
            WHERE AccountId IN :accountIds
            AND Name IN :names
            AND Id NOT IN :excludeIds
            WITH SYSTEM_MODE
        ];

        Map<String, String> namesByKey = new Map<String, String>();
        for (Opportunity existing : existingRecords) {
            namesByKey.put(key(existing.AccountId, existing.Name), existing.Name);
        }
        for (Opportunity candidate : candidates) {
            String candidateKey = key(candidate.AccountId, candidate.Name);
            String existingName = namesByKey.get(candidateKey);
            if (existingName != null) {
                candidate.addError(
                    'この商談は既に登録されています。商談名「' + existingName + '」'
                );
            } else {
                namesByKey.put(candidateKey, candidate.Name);
            }
        }
    }

    // 商談の更新時も重複チェックする。
    public static void checkOpportunitiesOnUpdate(
        List<Opportunity> newRecords,
        Map<Id, Opportunity> oldMap
    ) {
        List<Opportunity> changed = new List<Opportunity>();
        for (Opportunity newRec : newRecords) {
            Opportunity oldRec = oldMap.get(newRec.Id);
            if (
                newRec.AccountId != oldRec.AccountId ||
                newRec.Name != oldRec.Name
            ) {
                changed.add(newRec);
            }
        }
        checkOpportunities(changed);
    }

    private static String key(Id accountId, String name) {
        // 取引先IDにはコロンが入らないため、最初のコロンでIDと商談名の境界が決まる。
        return String.valueOf(accountId) + ':' + name.toLowerCase();
    }
}
