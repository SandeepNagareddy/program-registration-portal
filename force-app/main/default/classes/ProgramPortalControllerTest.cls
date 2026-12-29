@IsTest
private class ProgramPortalControllerTest {
    static Program__c program() {
        Program__c p = new Program__c(Name = 'Test', Program_Date__c = Date.today().addDays(5),
            Max_Attendees__c = 5, Status__c = 'Open');
        insert p;
        return p;
    }
    static List<Contact> members() {
        List<Contact> list2 = new List<Contact>{ new Contact(LastName = 'One'), new Contact(LastName = 'Two') };
        insert list2;
        return list2;
    }

    @IsTest static void registerAndListOwnOnly() { // T8, T9
        Program__c p = program();
        List<Contact> c = members();
        insert new Program_Registration__c(Program__c = p.Id, Contact__c = c[1].Id, Status__c = 'Registered');

        ProgramPortalController.testContactId = c[0].Id;
        ProgramPortalController.registerMe(p.Id);

        System.assertEquals(1, ProgramPortalController.getMyRegistrations().size());
        System.assertEquals(1, ProgramPortalController.getOpenPrograms().size());
        try {
            ProgramPortalController.registerMe(p.Id);
            System.assert(false, 'Duplicate should fail');
        } catch (AuraHandledException e) {
            System.assertEquals(System.Label.REG_Duplicate, e.getMessage());
        }
    }
}