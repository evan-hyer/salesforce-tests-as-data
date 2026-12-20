@IsTest
private class CaseHandoffBulkTest {
    @IsTest static void twoHundredMixedCases() {
        Id agent = UserInfo.getUserId();
        Id team = CaseHandoffFactory.tier2();
        List<Case> tickets = new List<Case>();
        for (Integer i = 0; i < 200; i++) {
            tickets.add(CaseHandoffFactory.ticket('Batch ' + i, 'New',
                Math.mod(i, 2) == 0 ? 'High' : 'Medium', agent));
        }
        insert tickets;
        Set<Id> ids = new Map<Id, Case>(tickets).keySet();
        Set<Id> eligible = new Set<Id>();
        for (Integer i = 0; i < tickets.size(); i += 2) eligible.add(tickets[i].Id);

        Test.startTest();
        Integer queries = Limits.getQueries();
        Integer writes = Limits.getDmlStatements();
        Map<Id, String> outcomes = CaseHandoff.escalateMany(ids);
        Integer usedQueries = Limits.getQueries() - queries;
        Integer usedWrites = Limits.getDmlStatements() - writes;
        Test.stopTest();

        // Clean-org budget includes a savepoint and two collection writes.
        Assert.isTrue(usedQueries <= 2, 'SOQL budget exceeded: ' + usedQueries);
        Assert.isTrue(usedWrites <= 3, 'DML budget exceeded: ' + usedWrites);
        Assert.areEqual(ids, outcomes.keySet(), 'Every input needs one result');
        Set<Id> routed = new Set<Id>();
        List<Case> saved = [SELECT OwnerId FROM Case WHERE Id IN :ids];
        Assert.areEqual(200, saved.size());
        for (Case ticket : saved) {
            Boolean expected = eligible.contains(ticket.Id);
            Assert.areEqual(expected ? 'routed' : 'standardPriority', outcomes.get(ticket.Id), String.valueOf(ticket.Id));
            Assert.areEqual(expected ? team : agent, ticket.OwnerId, String.valueOf(ticket.Id));
            if (ticket.OwnerId == team) routed.add(ticket.Id);
        }
        Assert.areEqual(eligible, routed);
        Set<Id> parents = new Set<Id>();
        for (Task callback : [SELECT WhatId, OwnerId, ActivityDate FROM Task WHERE WhatId IN :ids]) {
            Assert.isTrue(parents.add(callback.WhatId), 'Duplicate callback on ' + callback.WhatId);
            Assert.areEqual(agent, callback.OwnerId);
            Assert.areEqual(Date.today(), callback.ActivityDate);
        }
        Assert.areEqual(eligible, parents, 'Only routed Cases get a callback');
    }

    @IsTest static void rejectOverLimitBeforeQuery() {
        List<Case> tickets = new List<Case>();
        for (Integer i = 0; i < 201; i++) tickets.add(CaseHandoffFactory.urgent('Limit ' + i));
        insert tickets;
        Set<Id> ids = new Map<Id, Case>(tickets).keySet();
        Test.startTest();
        try {
            CaseHandoff.escalateMany(ids);
            Assert.fail('201 IDs must fail');
        } catch (AuraHandledException ex) {
            Assert.areEqual('Select between 1 and 200 Cases.', ex.getMessage());
            Assert.areEqual(0, Limits.getQueries());
            Assert.areEqual(0, Limits.getDmlStatements());
        }
        Test.stopTest();
    }
}
