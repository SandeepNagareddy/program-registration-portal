public with sharing class ProgramRegistrationTriggerHandler {
    public static void run() {
        if (Trigger.isBefore) {
            ProgramRegistrationService.validate((List<Program_Registration__c>) Trigger.new,
                (Map<Id, Program_Registration__c>) Trigger.oldMap);
            return;
        }
        Set<Id> programIds = new Set<Id>();
        if (Trigger.new != null) {
            for (Program_Registration__c r : (List<Program_Registration__c>) Trigger.new) programIds.add(r.Program__c);
        }
        if (Trigger.old != null) {
            for (Program_Registration__c r : (List<Program_Registration__c>) Trigger.old) programIds.add(r.Program__c);
        }
        ProgramRegistrationService.recount(programIds);
    }
}