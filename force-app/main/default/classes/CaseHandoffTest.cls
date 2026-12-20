@IsTest
private class CaseHandoffTest {
    @TestSetup static void createOtherTeam() {
        Group other = new Group(Name = 'Handoff test team', Type = 'Queue',
            DeveloperName = 'HandoffTestOther');
        insert other;
        insert new QueueSobject(QueueId = other.Id, SobjectType = 'Case');
    }

    @IsTest static void runExamples() {
        String csv = [SELECT Body FROM StaticResource WHERE Name = 'CaseHandoffExamples'].Body.toString();
        List<String> rows = csv.trim().split('\\r?\\n');
        Assert.areEqual('scenario,status,priority,initialOwner,clicks,outcome,finalOwner,callbacks,callbackOwner,due', rows.remove(0));
        Map<String, Date> dates = new Map<String, Date>{
            'today' => Date.today(), 'tomorrow' => Date.today().addDays(1)
        };
        Assert.areEqual(8, rows.size(), 'Review the scenario count when changing the table');
        Map<String, Id> owners = new Map<String, Id>{'agent' => UserInfo.getUserId()};
        for (Group team : [SELECT Id, DeveloperName FROM Group WHERE Type = 'Queue'
                AND DeveloperName IN ('Support_Tier_2','HandoffTestOther')]) {
            owners.put(team.DeveloperName == 'Support_Tier_2' ? 'tier2' : 'other', team.Id);
        }
        Assert.areEqual(3, owners.size());
        Map<String, List<String>> examples = new Map<String, List<String>>();
        Set<String> inputs = new Set<String>();
        List<Case> tickets = new List<Case>();
        for (String row : rows) {
            List<String> c = row.split(',');
            Assert.areEqual(10, c.size(), row);
            Assert.isTrue(String.isNotBlank(c[0]) && !examples.containsKey(c[0]), row);
            Assert.isTrue(inputs.add(String.join(new List<String>{c[1],c[2],c[3],c[4]}, ',')), row);
            Assert.isTrue(owners.containsKey(c[3]) && owners.containsKey(c[6]), row);
            Assert.isTrue(c[4] == '1' || c[4] == '2', row);
            Assert.isTrue((c[7] == '0' && c[8] == 'none' && c[9] == 'none') ||
                (c[7] == '1' && owners.containsKey(c[8]) && dates.containsKey(c[9])), row);
            examples.put(c[0], c);
            tickets.add(new Case(Subject = c[0], Status = c[1], Priority = c[2],
                Origin = 'Phone', OwnerId = owners.get(c[3])));
        }
        insert tickets;
        Test.startTest();
        for (Case ticket : tickets) {
            List<String> c = examples.get(ticket.Subject);
            String result;
            for (Integer i = 0; i < Integer.valueOf(c[4]); i++) {
                result = CaseHandoff.escalate(ticket.Id);
            }
            Assert.areEqual(c[5], result, c[0] + ' outcome');
        }
        Test.stopTest();

        List<Case> saved = [SELECT Subject, OwnerId, Status, Priority,
            (SELECT OwnerId, ActivityDate, Subject, Status, Priority FROM Tasks)
            FROM Case WHERE Id IN :tickets];
        Assert.areEqual(rows.size(), saved.size());
        for (Case ticket : saved) {
            String label = ticket.Subject;
            List<String> c = examples.get(label);
            Assert.areEqual(owners.get(c[6]), ticket.OwnerId, label + ' owner');
            Assert.areEqual(c[1], ticket.Status, label + ' status');
            Assert.areEqual(c[2], ticket.Priority, label + ' priority');
            Assert.areEqual(Integer.valueOf(c[7]), ticket.Tasks.size(), label + ' callback count');
            for (Task callback : ticket.Tasks) {
                Assert.areEqual(owners.get(c[8]), callback.OwnerId, label + ' callback owner');
                Assert.areEqual(dates.get(c[9]), callback.ActivityDate, label + ' due date');
                Assert.areEqual('Update customer on Tier 2 handoff', callback.Subject, label);
                Assert.areEqual('Not Started', callback.Status, label);
                Assert.areEqual('High', callback.Priority, label);
            }
        }
    }

    @IsTest static void rejectMissingId() {
        Integer before = Limits.getDmlStatements();
        try {
            CaseHandoff.escalate(null);
            Assert.fail('A missing Case ID must be rejected');
        } catch (AuraHandledException expected) {
            Assert.areEqual(before, Limits.getDmlStatements());
        }
    }
}
