public with sharing class CaseHandoff {
    @AuraEnabled
    public static String escalate(Id caseId) {
        return escalateMany(new Set<Id>{caseId}).get(caseId);
    }

    // Apex callers submit distinct Case IDs. Results are keyed by ID, never query order.
    public static Map<Id, String> escalateMany(Set<Id> caseIds) {
        if (caseIds == null || caseIds.isEmpty() || caseIds.size() > 200) {
            throw failure('Select between 1 and 200 Cases.');
        }
        for (Id recordId : caseIds) {
            if (recordId == null || recordId.getSObjectType() != Case.SObjectType) {
                throw failure('Select a Case.');
            }
        }
        List<Group> teams = [
            SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Support_Tier_2'
        ];
        if (teams.isEmpty()) throw failure('Tier 2 queue unavailable.');
        return route(caseIds, teams[0].Id);
    }

    @TestVisible
    private static Map<Id, String> route(Set<Id> caseIds, Id queueId) {
        List<Case> tickets;
        try {
            tickets = [
                SELECT Id, OwnerId, Priority, IsClosed FROM Case
                WHERE Id IN :caseIds WITH USER_MODE FOR UPDATE
            ];
        } catch (QueryException ex) {
            throw failure('Cannot read or lock the selected Cases.');
        }
        if (tickets.size() != caseIds.size()) throw failure('Case unavailable.');

        Map<Id, String> results = new Map<Id, String>();
        List<Task> callbacks = new List<Task>();
        List<Case> transfers = new List<Case>();
        for (Case ticket : tickets) {
            String outcome = decision(ticket, queueId);
            results.put(ticket.Id, outcome);
            if (outcome != 'routed') continue;
            callbacks.add(new Task(
                WhatId = ticket.Id, OwnerId = ticket.OwnerId, ActivityDate = Date.today(),
                Subject = 'Update customer on Tier 2 handoff', Priority = 'High',
                Status = 'Not Started'
            ));
            transfers.add(new Case(Id = ticket.Id, OwnerId = queueId));
        }
        if (transfers.isEmpty()) return results;

        // An Apex caller may catch the error and continue its own transaction.
        Savepoint checkpoint = Database.setSavepoint();
        try {
            insert as user callbacks;
            update as user transfers;
        } catch (Exception ex) {
            Database.rollback(checkpoint);
            if (ex instanceof DmlException) throw failure('Handoff could not be saved.');
            throw ex;
        }
        return results;
    }

    private static String decision(Case ticket, Id queueId) {
        if (ticket.IsClosed) return 'closed';
        if (ticket.OwnerId == queueId) return 'alreadyRouted';
        if (ticket.OwnerId != UserInfo.getUserId()) return 'notOwner';
        if (ticket.Priority != 'High') return 'standardPriority';
        return 'routed';
    }

    private static AuraHandledException failure(String message) {
        AuraHandledException error = new AuraHandledException(message);
        error.setMessage(message);
        return error;
    }
}
