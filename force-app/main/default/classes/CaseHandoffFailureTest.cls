@IsTest
private class CaseHandoffFailureTest {
    private static void rejectId(Id value) {
        Test.startTest();
        try {
            CaseHandoff.escalate(value);
            Assert.fail('Expected input rejection');
        } catch (AuraHandledException ex) {
            Assert.areEqual('Select a Case.', ex.getMessage());
            Assert.areEqual(0, Limits.getDmlStatements());
        }
        Test.stopTest();
    }

    @IsTest static void missingId() { rejectId(null); }
    @IsTest static void wrongObject() { rejectId(UserInfo.getUserId()); }

    @IsTest static void emptyBatch() {
        Test.startTest();
        try {
            CaseHandoff.escalateMany(new Set<Id>());
            Assert.fail('An empty request must fail');
        } catch (AuraHandledException ex) {
            Assert.areEqual('Select between 1 and 200 Cases.', ex.getMessage());
            Assert.areEqual(0, Limits.getDmlStatements());
        }
        Test.stopTest();
    }

    @IsTest static void unavailableCaseRejectsWholeBatch() {
        Case valid = CaseHandoffFactory.urgent('Available');
        Case missing = CaseHandoffFactory.urgent('Removed');
        insert new List<Case>{valid, missing};
        delete missing;
        Test.startTest();
        try {
            CaseHandoff.escalateMany(new Set<Id>{valid.Id, missing.Id});
            Assert.fail('A missing record must stop the batch');
        } catch (AuraHandledException ex) {
            Assert.areEqual('Case unavailable.', ex.getMessage());
            Assert.areEqual(0, Limits.getDmlStatements());
        }
        Test.stopTest();
        CaseHandoffFactory.assertUnchanged(valid.Id, valid.OwnerId);
    }

    @IsTest static void failedTransferRollsBackCallbacks() {
        Case first = CaseHandoffFactory.urgent('First');
        Case second = CaseHandoffFactory.urgent('Second');
        insert new List<Case>{first, second};
        // A Case ID cannot own a Case. Exercise the real update after the Task insert.
        Test.startTest();
        try {
            CaseHandoff.route(new Set<Id>{first.Id, second.Id}, first.Id);
            Assert.fail('The invalid owner must fail');
        } catch (AuraHandledException ex) {
            Assert.areEqual('Handoff could not be saved.', ex.getMessage());
            Assert.isTrue(Limits.getDmlRows() >= 2, 'Expected the callback insert to run');
        }
        Test.stopTest();
        CaseHandoffFactory.assertUnchanged(first.Id, first.OwnerId);
        CaseHandoffFactory.assertUnchanged(second.Id, second.OwnerId);
    }
}
