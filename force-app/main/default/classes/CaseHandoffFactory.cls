@IsTest
public class CaseHandoffFactory {
    public static Case ticket(String label, String status, String priority, Id owner) {
        return new Case(Subject = label, Status = status, Priority = priority,
            Origin = 'Phone', OwnerId = owner);
    }

    public static Case urgent(String label) {
        return ticket(label, 'New', 'High', UserInfo.getUserId());
    }

    public static User actor(String profileName, String alias) {
        String address = alias + '.' + UserInfo.getOrganizationId() + '.' +
            EncodingUtil.convertToHex(Crypto.generateAesKey(128)) + '@example.invalid';
        return new User(ProfileId = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1].Id,
            Username = address, Email = address, Alias = alias, LastName = alias,
            TimeZoneSidKey = 'America/New_York', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
    }

    public static Id tier2() {
        return [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Support_Tier_2'].Id;
    }

    public static void assertUnchanged(Id caseId, Id owner) {
        Assert.areEqual(owner, [SELECT OwnerId FROM Case WHERE Id = :caseId].OwnerId, 'Case owner');
        Assert.areEqual(0, [SELECT count() FROM Task WHERE WhatId = :caseId], 'Unexpected callback');
    }
}
