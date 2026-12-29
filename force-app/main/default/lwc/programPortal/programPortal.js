import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import Toast from 'lightning/toast';
import getOpenPrograms from '@salesforce/apex/ProgramPortalController.getOpenPrograms';
import getMyRegistrations from '@salesforce/apex/ProgramPortalController.getMyRegistrations';
import registerMe from '@salesforce/apex/ProgramPortalController.registerMe';

export default class ProgramPortal extends LightningElement {
    saving = false;
    @wire(getOpenPrograms) programs;
    @wire(getMyRegistrations) mine;

    async register(event) {
        this.saving = true;
        try {
            await registerMe({ programId: event.target.dataset.id });
            Toast.show({ label: 'Registered successfully', variant: 'success' }, this);
        } catch (error) {
            Toast.show({ label: error.body.message, variant: 'error' }, this);
        }
        await Promise.all([refreshApex(this.programs), refreshApex(this.mine)]);
        this.saving = false;
    }
}