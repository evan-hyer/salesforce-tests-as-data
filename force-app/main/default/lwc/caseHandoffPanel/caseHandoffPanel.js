import { LightningElement, api } from 'lwc';
import escalate from '@salesforce/apex/CaseHandoff.escalate';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

const outcomes = {
    routed: 'Sent to Tier 2. Your customer callback is due today.',
    alreadyRouted: 'Tier 2 already owns this case. No new callback was created.',
    closed: 'This case is closed. No changes made.',
    notOwner: 'Only the current case owner can send it to Tier 2.',
    standardPriority: 'Only High priority cases qualify for this handoff.'
};

export default class CaseHandoffPanel extends LightningElement {
    currentId;
    pending = false;
    message = '';
    version = 0;

    @api
    get recordId() { return this.currentId; }
    set recordId(value) {
        if (value === this.currentId) return;
        this.currentId = value;
        this.version++;
        this.pending = false;
        this.message = '';
    }

    get disabled() { return this.pending || !this.recordId; }

    async handoff() {
        if (this.disabled) return;
        const recordId = this.recordId;
        const version = this.version;
        this.pending = true;
        this.message = 'Checking case ownership and priority…';
        try {
            const result = await escalate({ caseId: recordId });
            if (version === this.version) this.message = outcomes[result];
            if (result === 'routed') {
                try {
                    await notifyRecordUpdateAvailable([{ recordId }]);
                } catch {
                    if (version === this.version) this.message += ' Refresh the page to see the new owner.';
                }
            }
        } catch {
            if (version === this.version) {
                this.message = 'Could not confirm the handoff. Refresh the case and check your access before retrying.';
            }
        } finally {
            if (version === this.version) this.pending = false;
        }
    }
}
