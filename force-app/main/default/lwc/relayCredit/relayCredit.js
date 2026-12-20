import { LightningElement } from 'lwc';
import quote from '@salesforce/apex/RelayController.calculate';

const reasons = {
    belowMinimum: 'Under one hour', maintenance: 'Scheduled maintenance',
    standard: 'Standard (10%)', extended: 'Extended (25%)', capped: 'Maximum applied'
};

export default class RelayCredit extends LightningElement {
    message = '';
    version = 0;

    reset() {
        this.version++;
        this.message = '';
    }

    async calculate() {
        const inputs = [...this.template.querySelectorAll('lightning-input')];
        if (!inputs.map(field => field.reportValidity()).every(Boolean)) return;
        const [fee, duration, planned] = inputs;
        const request = ++this.version;
        this.message = 'Calculating…';
        try {
            const result = await quote({
                feeCents: Math.round(Number(fee.value) * 100),
                minutes: Number(duration.value),
                planned: planned.checked
            });
            if (request === this.version) {
                this.message = '$' + (result.creditCents / 100).toFixed(2) + ' · ' + reasons[result.reason];
            }
        } catch {
            if (request === this.version) this.message = 'Unable to calculate. Check inputs and Apex access.';
        }
    }
}
