@IsTest
private class CaseHandoffTest {
    @TestSetup static void createOtherTeam() {
        Group team = new Group(Name = 'Handoff test team', Type = 'Queue',
            DeveloperName = 'HandoffTestOther');
        insert team;
        insert new QueueSobject(QueueId = team.Id, SobjectType = 'Case');
    }

    private class Scenario {
        String name;
        String status;
        String priority;
        String initialOwner;
        Integer clicks;
        String outcome;
        String finalOwner;
        Integer callbacks;
        String callbackOwner;
        Date due;

        Scenario(String row, Set<String> owners) {
            List<String> fields = row.split(',');
            Assert.areEqual(10, fields.size(), row);
            name = fields[0];
            status = fields[1];
            priority = fields[2];
            initialOwner = fields[3];
            clicks = Integer.valueOf(fields[4]);
            outcome = fields[5];
            finalOwner = fields[6];
            callbacks = Integer.valueOf(fields[7]);
            callbackOwner = fields[8];
            Assert.isTrue(String.isNotBlank(name) && String.isNotBlank(outcome), row);
            Assert.isTrue(new Set<String>{'New','Closed'}.contains(status), row);
            Assert.isTrue(new Set<String>{'High','Medium','Low'}.contains(priority), row);
            Assert.isTrue(owners.contains(initialOwner) && owners.contains(finalOwner), row);
            Assert.isTrue(clicks == 1 || clicks == 2, row);
            if (callbacks == 0) {
                Assert.areEqual('none', callbackOwner, row);
                Assert.areEqual('none', fields[9], row);
            } else {
                Assert.areEqual(1, callbacks, row);
                Assert.isTrue(owners.contains(callbackOwner), row);
                Assert.isTrue(fields[9] == 'today' || fields[9] == 'tomorrow', row);
                due = fields[9] == 'today' ? Date.today() : Date.today().addDays(1);
            }
        }
    }

    private static Scenario readScenario(String name, Set<String> owners) {
        String csv = [SELECT Body FROM StaticResource WHERE Name = 'CaseHandoffExamples'].Body.toString();
        List<String> rows = csv.trim().split('\\r?\\n');
        Assert.areEqual('scenario,status,priority,initialOwner,clicks,outcome,finalOwner,callbacks,callbackOwner,due', rows.remove(0));
        Map<String, Scenario> examples = new Map<String, Scenario>();
        Set<String> inputs = new Set<String>();
        for (String row : rows) {
            Scenario example = new Scenario(row, owners);
            Assert.isFalse(examples.containsKey(example.name), 'Duplicate scenario ' + example.name);
            String key = example.status + ':' + example.priority + ':' + example.initialOwner + ':' + example.clicks;
            Assert.isTrue(inputs.add(key), 'Repeated inputs in ' + example.name);
            examples.put(example.name, example);
        }
        Assert.areEqual(new Set<String>{'urgent','repeat-click','normal','low','resolved',
            'in-queue','closed-in-queue','other-team'}, examples.keySet(), 'Keep test methods aligned with CSV');
        return examples.get(name);
    }

    private static void check(String name) {
        Map<String, Id> owners = new Map<String, Id>{
            'agent' => UserInfo.getUserId(), 'tier2' => CaseHandoffFactory.tier2(),
            'other' => [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'HandoffTestOther'].Id
        };
        Scenario scenario = readScenario(name, owners.keySet());
        Case ticket = CaseHandoffFactory.ticket(name, scenario.status, scenario.priority,
            owners.get(scenario.initialOwner));
        insert ticket;

        Test.startTest();
        String outcome;
        for (Integer i = 0; i < scenario.clicks; i++) {
            outcome = CaseHandoff.escalate(ticket.Id);
        }
        Test.stopTest();

        Assert.areEqual(scenario.outcome, outcome, name + ' outcome');
        Case saved = [SELECT OwnerId, Status, Priority,
            (SELECT OwnerId, ActivityDate, Subject, Status, Priority FROM Tasks)
            FROM Case WHERE Id = :ticket.Id];
        Assert.areEqual(owners.get(scenario.finalOwner), saved.OwnerId, name + ' owner');
        Assert.areEqual(scenario.status, saved.Status, name + ' status');
        Assert.areEqual(scenario.priority, saved.Priority, name + ' priority');
        Assert.areEqual(scenario.callbacks, saved.Tasks.size(), name + ' callback count');
        for (Task callback : saved.Tasks) {
            Assert.areEqual(owners.get(scenario.callbackOwner), callback.OwnerId, name + ' callback owner');
            Assert.areEqual(scenario.due, callback.ActivityDate, name + ' due date');
            Assert.areEqual('Update customer on Tier 2 handoff', callback.Subject, name);
            Assert.areEqual('Not Started', callback.Status, name);
            Assert.areEqual('High', callback.Priority, name);
        }
    }

    @IsTest static void urgent() { check('urgent'); }
    @IsTest static void repeatClick() { check('repeat-click'); }
    @IsTest static void normal() { check('normal'); }
    @IsTest static void low() { check('low'); }
    @IsTest static void resolved() { check('resolved'); }
    @IsTest static void inQueue() { check('in-queue'); }
    @IsTest static void closedInQueue() { check('closed-in-queue'); }
    @IsTest static void otherTeam() { check('other-team'); }
}
