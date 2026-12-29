import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import Toast from 'lightning/toast';
import getOpenPrograms from '@salesforce/apex/ProgramPortalController.getOpenPrograms';
import getMyRegistrations from '@salesforce/apex/ProgramPortalController.getMyRegistrations';
import registerMe from '@salesforce/apex/ProgramPortalController.registerMe';
import cancelMyRegistration from '@salesforce/apex/ProgramPortalController.cancelMyRegistration';

export default class ProgramPortal extends LightningElement {
    saving = false;
    @wire(getOpenPrograms) programs;
    @wire(getMyRegistrations) mine;

    register(event) {
        const programId = event.target.dataset.id;
        this.run(() => registerMe({ programId }), 'Registered successfully');
    }

    cancel(event) {
        const registrationId = event.target.dataset.id;
        this.run(() => cancelMyRegistration({ registrationId }), 'Registration cancelled');
    }

    async run(action, message) {
        this.saving = true;
        try {
            await action();
            Toast.show({ label: message, variant: 'success' }, this);
        } catch (error) {
            Toast.show({ label: error.body.message, variant: 'error' }, this);
        }
        await Promise.all([refreshApex(this.programs), refreshApex(this.mine)]);
        this.saving = false;
    }
}