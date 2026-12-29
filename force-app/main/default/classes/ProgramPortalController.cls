public with sharing class ProgramPortalController {
    @TestVisible private static Id testContactId;

    private static Id myContactId() {
        if (Test.isRunningTest() && testContactId != null) return testContactId;
        return [SELECT ContactId FROM User WHERE Id = :UserInfo.getUserId()].ContactId;
    }

    @AuraEnabled(cacheable=true)
    public static List<Program__c> getOpenPrograms() {
        return [SELECT Id, Name, Program_Date__c, Seats_Left__c FROM Program__c
                WHERE Status__c = 'Open' WITH USER_MODE ORDER BY Program_Date__c];
    }

    @AuraEnabled(cacheable=true)
    public static List<Program_Registration__c> getMyRegistrations() {
        Id contactId = myContactId();
        if (contactId == null) return new List<Program_Registration__c>();
        return [SELECT Id, Program__r.Name, Program__r.Program_Date__c FROM Program_Registration__c
                WHERE Contact__c = :contactId AND Status__c = 'Registered' WITH USER_MODE];
    }

    @AuraEnabled
    public static void registerMe(Id programId) {
        Id contactId = myContactId();
        if (contactId == null) throw clean('Only portal members can register.');
        try {
            insert as user new Program_Registration__c(Program__c = programId,
                Contact__c = contactId, Status__c = 'Registered');
        } catch (DmlException e) {
            throw clean(e.getDmlMessage(0));
        }
    }

    @AuraEnabled
    public static void cancelMyRegistration(Id registrationId) {
        Id contactId = myContactId();
        List<Program_Registration__c> rows = [SELECT Id FROM Program_Registration__c
            WHERE Id = :registrationId AND Contact__c = :contactId
            AND Status__c = 'Registered' WITH USER_MODE];
        if (contactId == null || rows.isEmpty()) throw clean(System.Label.REG_Cancel_Not_Allowed);
        rows[0].Status__c = 'Cancelled';
        try {
            update as user rows;
        } catch (DmlException e) {
            throw clean(e.getDmlMessage(0));
        }
    }

    private static AuraHandledException clean(String message) {
        AuraHandledException ex = new AuraHandledException(message);
        ex.setMessage(message);
        return ex;
    }
}