@IsTest
private class DuplicateRecordHandlerTest {
    @IsTest
    static void accountsRejectDuplicatesInTwoHundredRows() {
        insert new Account(Name = 'ABC', Phone = '03-1111-2222');
        List<Account> rows = new List<Account>{
            new Account(Name = 'abc', Phone = '03-1111-2222'),
            new Account(Name = 'バッチ内取引先', Phone = '03-1111-2222'),
            new Account(Name = 'バッチ内取引先', Phone = '03-1111-2222'),
            new Account(Name = 'ABC', Phone = '03-1111-3333')
        };
        for (Integer i = rows.size(); i < 200; i++) {
            rows.add(
                new Account(Name = '新規取引先 ' + i, Phone = '03-1111-2222')
            );
        }

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(rows, false);
        Test.stopTest();

        System.assertEquals(200, results.size());
        assertRejected(
            results[0],
            'この取引先は既に登録されています。取引先名「ABC」'
        );
        assertRejected(
            results[2],
            'この取引先は既に登録されています。取引先名「バッチ内取引先」'
        );
        for (Integer i = 0; i < results.size(); i++) {
            if (i != 0 && i != 2) {
                System.assert(results[i].isSuccess(), '保存できる行 ' + i);
            }
        }
    }

    @IsTest
    static void opportunitiesRejectDuplicatesInTwoHundredRows() {
        Account first = new Account(Name = '第一取引先');
        Account second = new Account(Name = '第二取引先');
        insert new List<Account>{ first, second };
        String stage = activeStage();
        insert opportunity(first.Id, 'ABC', stage);

        List<Opportunity> rows = new List<Opportunity>{
            opportunity(first.Id, 'abc', stage),
            opportunity(second.Id, '登録済み商談', stage),
            opportunity(second.Id, '登録済み商談', stage)
        };
        for (Integer i = rows.size(); i < 200; i++) {
            rows.add(opportunity(first.Id, '新規商談 ' + i, stage));
        }

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(rows, false);
        Test.stopTest();

        System.assertEquals(200, results.size());
        assertRejected(
            results[0],
            'この商談は既に登録されています。商談名「ABC」'
        );
        assertRejected(
            results[2],
            'この商談は既に登録されています。商談名「登録済み商談」'
        );
        for (Integer i = 0; i < results.size(); i++) {
            if (i != 0 && i != 2) {
                System.assert(results[i].isSuccess(), '保存できる行 ' + i);
            }
        }
    }

    @IsTest
    static void updatesRejectDuplicates() {
        Account existingAccount = new Account(
            Name = 'ABC',
            Phone = '03-1234-5678'
        );
        Account accountToUpdate = new Account(
            Name = 'XYZ',
            Phone = '03-9876-5432'
        );
        insert new List<Account>{ existingAccount, accountToUpdate };

        String stage = activeStage();
        Opportunity existingDeal = opportunity(existingAccount.Id, '更新契約', stage);
        Opportunity dealToRename = opportunity(existingAccount.Id, '新規契約', stage);
        Opportunity dealToMove = opportunity(accountToUpdate.Id, '更新契約', stage);
        insert new List<Opportunity>{ existingDeal, dealToRename, dealToMove };

        Test.startTest();

        Database.SaveResult duplicateAccountResult = Database.update(
            new Account(
                Id = accountToUpdate.Id,
                Name = existingAccount.Name,
                Phone = existingAccount.Phone
            ),
            false
        );

        List<Database.SaveResult> duplicateOpportunityResults = Database.update(
            new List<Opportunity>{
                new Opportunity(
                    Id = dealToRename.Id,
                    Name = existingDeal.Name,
                    AccountId = dealToRename.AccountId
                ),
                new Opportunity(
                    Id = dealToMove.Id,
                    Name = dealToMove.Name,
                    AccountId = existingAccount.Id
                )
            },
            false
        );

        Database.SaveResult accountDescriptionResult = Database.update(
            new Account(
                Id = existingAccount.Id,
                Name = existingAccount.Name,
                Phone = existingAccount.Phone,
                Description = '取引先の説明を更新'
            ),
            false
        );

        Database.SaveResult opportunityDescriptionResult = Database.update(
            new Opportunity(
                Id = existingDeal.Id,
                Name = existingDeal.Name,
                AccountId = existingDeal.AccountId,
                Description = '商談の説明を更新'
            ),
            false
        );

        Test.stopTest();

        assertRejected(
            duplicateAccountResult,
            'この取引先は既に登録されています。取引先名「ABC」'
        );

        String expectedOpportunityError =
            'この商談は既に登録されています。商談名「更新契約」';
        assertRejected(duplicateOpportunityResults[0], expectedOpportunityError);
        assertRejected(duplicateOpportunityResults[1], expectedOpportunityError);

        System.assert(
            accountDescriptionResult.isSuccess(),
            '照合項目が同じ取引先の説明は更新できる'
        );
        System.assert(
            opportunityDescriptionResult.isSuccess(),
            '照合項目が同じ商談の説明は更新できる'
        );
    }

    @IsTest
    static void insertsTwoAccountsWhenAllPhonesAreBlank() {
        List<Account> rows = new List<Account>{
            new Account(Name = '電話なし取引先'),
            new Account(Name = '電話なし取引先')
        };

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(rows, false);
        Test.stopTest();

        System.assertEquals(2, results.size());
        System.assert(
            results[0].isSuccess(),
            '1件目の電話番号なし取引先を登録できる'
        );
        System.assert(
            results[1].isSuccess(),
            '2件目の電話番号なし取引先を登録できる'
        );
    }

    private static void assertRejected(
        Database.SaveResult result,
        String expectedMessage
    ) {
        System.assertEquals(false, result.isSuccess());
        System.assertEquals(
            StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
            result.getErrors()[0].getStatusCode()
        );
        System.assertEquals(expectedMessage, result.getErrors()[0].getMessage());
    }

    private static Opportunity opportunity(
        Id accountId,
        String name,
        String stage
    ) {
        return new Opportunity(
            AccountId = accountId,
            Name = name,
            StageName = stage,
            CloseDate = Date.today().addDays(30)
        );
    }

    private static String activeStage() {
        for (
            Schema.PicklistEntry entry :
                Opportunity.StageName.getDescribe().getPicklistValues()
        ) {
            if (entry.isActive()) {
                return entry.getValue();
            }
        }
        return null;
    }
}
