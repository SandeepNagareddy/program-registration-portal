trigger ProgramRegistrationTrigger on Program_Registration__c (before insert, before update, after insert, after update, after delete) {
    ProgramRegistrationTriggerHandler.run();
}