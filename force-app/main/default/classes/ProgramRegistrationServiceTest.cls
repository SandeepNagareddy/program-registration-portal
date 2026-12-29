@IsTest
private class ProgramRegistrationServiceTest {
    static Program__c program(Integer max, String status) {
        Program__c p = new Program__c(Name = 'Test', Program_Date__c = Date.today().addDays(10),
            Max_Attendees__c = max, Status__c = status);
        insert p;
        return p;
    }
    static List<Contact> contacts(Integer n) {
        List<Contact> members = new List<Contact>();
        for (Integer i = 0; i < n; i++) members.add(new Contact(LastName = 'Member ' + i));
        insert members;
        return members;
    }
    static Program_Registration__c reg(Program__c p, Contact c) {
        return new Program_Registration__c(Program__c = p.Id, Contact__c = c.Id, Status__c = 'Registered');
    }
    static void check(Program__c p, Integer count, String status) {
        Program__c x = [SELECT Registered_Count__c, Status__c FROM Program__c WHERE Id = :p.Id];
        System.assertEquals(count, x.Registered_Count__c.intValue());
        System.assertEquals(status, x.Status__c);
    }
    static void expectError(Program_Registration__c r, String message) {
        Database.SaveResult result = Database.insert(r, false);
        System.assert(!result.isSuccess(), 'Should fail');
        System.assertEquals(message, result.getErrors()[0].getMessage());
    }

    @IsTest static void countAndFull() { // T1, T2, T3
        Program__c p = program(2, 'Open');
        List<Contact> c = contacts(3);
        insert reg(p, c[0]);
        check(p, 1, 'Open');
        insert reg(p, c[1]);
        check(p, 2, 'Full');
        expectError(reg(p, c[2]), System.Label.REG_Program_Full);
        check(p, 2, 'Full');
    }
    @IsTest static void cancelledAndDuplicate() { // T4, T5
        List<Contact> c = contacts(1);
        expectError(reg(program(5, 'Cancelled'), c[0]), System.Label.REG_Program_Cancelled);
        Program__c p = program(5, 'Open');
        insert reg(p, c[0]);
        expectError(reg(p, c[0]), System.Label.REG_Duplicate);
    }
    @IsTest static void cancelAndDelete() { // T6
        Program__c p = program(1, 'Open');
        List<Contact> c = contacts(2);
        Program_Registration__c r = reg(p, c[0]);
        insert r;
        r.Status__c = 'Cancelled';
        update r;
        check(p, 0, 'Open');
        Program_Registration__c second = reg(p, c[1]);
        insert second;
        delete second;
        check(p, 0, 'Open');
    }
    @IsTest static void bulkRegistrations() { // T7
        List<Program__c> programs = new List<Program__c>();
        for (Integer i = 0; i < 4; i++) programs.add(program(50, 'Open'));
        List<Contact> c = contacts(50);
        List<Program_Registration__c> regs = new List<Program_Registration__c>();
        for (Program__c p : programs) for (Contact x : c) regs.add(reg(p, x));
        Test.startTest();
        insert regs;
        Test.stopTest();
        for (Program__c p : programs) check(p, 50, 'Full');
    }
    @IsTest static void noOverbookingInOneBatch() {
        Program__c p = program(1, 'Open');
        List<Contact> c = contacts(2);
        Database.SaveResult[] res = Database.insert(new List<Program_Registration__c>{ reg(p, c[0]), reg(p, c[1]) }, false);
        System.assert(res[0].isSuccess());
        System.assert(!res[1].isSuccess());
        check(p, 1, 'Full');
    }
}