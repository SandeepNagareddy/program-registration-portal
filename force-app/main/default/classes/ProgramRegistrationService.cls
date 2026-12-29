public with sharing class ProgramRegistrationService {
    // R1-R3: runs before save
    public static void validate(List<Program_Registration__c> records, Map<Id, Program_Registration__c> oldMap) {
        List<Program_Registration__c> toCheck = new List<Program_Registration__c>();
        List<Boolean> needsSeat = new List<Boolean>();
        Set<Id> programIds = new Set<Id>();
        Set<Id> contactIds = new Set<Id>();

        for (Program_Registration__c r : records) {
            if (r.Status__c != 'Registered') continue;
            Program_Registration__c old = oldMap == null ? null : oldMap.get(r.Id);
            Boolean takesSeat = old == null || old.Status__c != 'Registered' || old.Program__c != r.Program__c;
            if (!takesSeat && old.Contact__c == r.Contact__c) continue;
            toCheck.add(r);
            needsSeat.add(takesSeat);
            programIds.add(r.Program__c);
            contactIds.add(r.Contact__c);
        }
        if (toCheck.isEmpty()) return;

        SystemAccess access = new SystemAccess();
        Map<Id, Program__c> programs = access.lockPrograms(programIds);

        Set<String> taken = new Set<String>();
        for (Program_Registration__c e : [SELECT Program__c, Contact__c FROM Program_Registration__c
                WHERE Program__c IN :programIds AND Contact__c IN :contactIds
                AND Status__c = 'Registered' AND Id NOT IN :records WITH SYSTEM_MODE]) {
            taken.add(e.Program__c + '|' + e.Contact__c);
        }

        Map<Id, Integer> used = new Map<Id, Integer>();
        for (Integer i = 0; i < toCheck.size(); i++) {
            Program_Registration__c r = toCheck[i];
            Program__c p = programs.get(r.Program__c);
            if (p == null) continue;
            if (!used.containsKey(p.Id)) used.put(p.Id, p.Registered_Count__c == null ? 0 : p.Registered_Count__c.intValue());
            String key = r.Program__c + '|' + r.Contact__c;

            if (p.Status__c == 'Cancelled') {
                r.addError(System.Label.REG_Program_Cancelled);
            } else if (taken.contains(key)) {
                r.addError(System.Label.REG_Duplicate);
            } else if (needsSeat[i] && (p.Status__c == 'Full' || used.get(p.Id) >= p.Max_Attendees__c)) {
                r.addError(System.Label.REG_Program_Full);
            } else {
                taken.add(key);
                if (needsSeat[i]) used.put(p.Id, used.get(p.Id) + 1);
            }
        }
    }

    // R4-R5: runs after save and delete
    public static void recount(Set<Id> programIds) {
        programIds.remove(null);
        if (!programIds.isEmpty()) new SystemAccess().updateCounts(programIds);
    }

    // Exception: the count must include all registrations, so sharing is skipped only here
    private without sharing class SystemAccess {
        Map<Id, Program__c> lockPrograms(Set<Id> ids) {
            return new Map<Id, Program__c>([SELECT Status__c, Max_Attendees__c, Registered_Count__c
                FROM Program__c WHERE Id IN :ids WITH SYSTEM_MODE FOR UPDATE]);
        }

        void updateCounts(Set<Id> ids) {
            Map<Id, Integer> counts = new Map<Id, Integer>();
            for (AggregateResult a : [SELECT Program__c pid, COUNT(Id) total FROM Program_Registration__c
                    WHERE Program__c IN :ids AND Status__c = 'Registered'
                    WITH SYSTEM_MODE GROUP BY Program__c]) {
                counts.put((Id) a.get('pid'), (Integer) a.get('total'));
            }
            List<Program__c> programs = [SELECT Status__c, Max_Attendees__c FROM Program__c
                WHERE Id IN :ids WITH SYSTEM_MODE];
            for (Program__c p : programs) {
                Integer total = counts.containsKey(p.Id) ? counts.get(p.Id) : 0;
                p.Registered_Count__c = total;
                if (p.Status__c != 'Cancelled') p.Status__c = total >= p.Max_Attendees__c ? 'Full' : 'Open';
            }
            update as system programs;
        }
    }
}