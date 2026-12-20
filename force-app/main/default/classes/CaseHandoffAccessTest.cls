@IsTest
private class CaseHandoffAccessTest {
    @TestSetup static void createActors() {
        User agent = CaseHandoffFactory.actor('Standard User', 'hdagent');
        User limited = CaseHandoffFactory.actor('Minimum Access - Salesforce', 'hdlimit');
        insert new List<User>{agent, limited};
        Id accessId = [SELECT Id FROM PermissionSet WHERE Name = 'CaseHandoffAgent'].Id;
        insert new PermissionSetAssignment(AssigneeId = agent.Id, PermissionSetId = accessId);
    }

    private static User actor(String key) {
        String pattern = key + '.' + UserInfo.getOrganizationId() + '.%@example.invalid';
        return [SELECT Id FROM User WHERE Username LIKE :pattern];
    }

    @IsTest static void standardAgentCanTransferOwnedCase() {
        User agent = actor('hdagent');
        Case ticket = CaseHandoffFactory.ticket('Agent handoff', 'New', 'High', agent.Id);
        insert ticket;
        System.runAs(agent) {
            Test.startTest();
            String result = CaseHandoff.escalate(ticket.Id);
            Test.stopTest();
            Assert.areEqual('routed', result);
        }
        Assert.areEqual(CaseHandoffFactory.tier2(), [SELECT OwnerId FROM Case WHERE Id = :ticket.Id].OwnerId);
        Assert.areEqual(agent.Id, [SELECT OwnerId FROM Task WHERE WhatId = :ticket.Id].OwnerId);
    }

    @IsTest static void noCaseReadAccess() {
        User limited = actor('hdlimit');
        Case ticket = CaseHandoffFactory.urgent('Restricted');
        insert ticket;
        System.runAs(limited) {
            Assert.isFalse(Schema.sObjectType.Case.isAccessible(), 'Expected a profile without Case read access');
            Test.startTest();
            try {
                CaseHandoff.escalate(ticket.Id);
                Assert.fail('Case read permission must be enforced');
            } catch (AuraHandledException ex) {
                Assert.areEqual('Cannot read or lock the selected Cases.', ex.getMessage());
            }
            Test.stopTest();
        }
        CaseHandoffFactory.assertUnchanged(ticket.Id, ticket.OwnerId);
    }
}
