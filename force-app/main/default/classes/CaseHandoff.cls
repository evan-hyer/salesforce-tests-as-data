public with sharing class CaseHandoff {
    @AuraEnabled
    public static String escalate(Id caseId) {
        if (caseId == null || caseId.getSObjectType() != Case.SObjectType) {
            throw new AuraHandledException('Select a Case.');
        }
        // Serialize competing clicks and evaluate current state on the server.
        List<Case> found = [
            SELECT Id, OwnerId, Priority, IsClosed FROM Case
            WHERE Id = :caseId WITH USER_MODE FOR UPDATE
        ];
        if (found.isEmpty()) throw new AuraHandledException('Case unavailable.');
        Case ticket = found[0];
        if (ticket.IsClosed) return 'closed';
        Id queueId = [
            SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Support_Tier_2'
            LIMIT 1
        ].Id;
        if (ticket.OwnerId == queueId) return 'alreadyRouted';
        if (ticket.OwnerId != UserInfo.getUserId()) return 'notOwner';
        if (ticket.Priority != 'High') return 'standardPriority';

        // The agent keeps the customer callback after Tier 2 takes the Case.
        Task callback = new Task(
            WhatId = ticket.Id, OwnerId = ticket.OwnerId, ActivityDate = Date.today(),
            Subject = 'Update customer on Tier 2 handoff', Priority = 'High',
            Status = 'Not Started'
        );
        insert as user callback;
        Case transfer = new Case(Id = ticket.Id, OwnerId = queueId);
        update as user transfer;
        return 'routed';
    }
}
