public without sharing class AccountDuplicateHandler {
    public static void checkAccounts(List<Account> records) {
        List<Account> candidates = new List<Account>();
        Set<String> names = new Set<String>();
        Set<String> phones = new Set<String>();

        for (Account record : records) {
            if (String.isBlank(record.Name) || String.isBlank(record.Phone)) {
                continue;
            }
            candidates.add(record);
            names.add(record.Name);
            phones.add(record.Phone);
        }
        if (candidates.isEmpty()) {
            return;
        }

        Set<Id> excludeIds = new Set<Id>();
        for (Account candidate : candidates) {
            if (candidate.Id != null) {
                excludeIds.add(candidate.Id);
            }
        }

        // 作成者の共有設定で参照できない既存レコードも、重複チェックの対象にするためシステムモードで照合する。
        List<Account> existingRecords = [
            SELECT Id, Name, Phone
            FROM Account
            WHERE Name IN :names
            AND Phone IN :phones
            AND Id NOT IN :excludeIds
            WITH SYSTEM_MODE
        ];

        Map<String, String> namesByKey = new Map<String, String>();
        for (Account existing : existingRecords) {
            namesByKey.put(key(existing.Name, existing.Phone), existing.Name);
        }
        for (Account candidate : candidates) {
            String candidateKey = key(candidate.Name, candidate.Phone);
            String existingName = namesByKey.get(candidateKey);
            if (existingName != null) {
                candidate.addError(
                    'この取引先は既に登録されています。取引先名「' + existingName + '」'
                );
            } else {
                namesByKey.put(candidateKey, candidate.Name);
            }
        }
    }

    // 取引先の更新時も重複チェックする。
    public static void checkAccountsOnUpdate(
        List<Account> newRecords,
        Map<Id, Account> oldMap
    ) {
        List<Account> changed = new List<Account>();
        for (Account newRec : newRecords) {
            Account oldRec = oldMap.get(newRec.Id);
            if (newRec.Name != oldRec.Name || newRec.Phone != oldRec.Phone) {
                changed.add(newRec);
            }
        }
        checkAccounts(changed);
    }

    private static String key(String name, String phone) {
        return JSON.serialize(
            new List<String>{ name.toLowerCase(), phone.toLowerCase() }
        );
    }
}
