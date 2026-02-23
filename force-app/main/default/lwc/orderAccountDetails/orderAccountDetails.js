import { LightningElement, api, wire } from 'lwc';
import getChildAccount from '@salesforce/apex/OrderAccountDetailsController.getChildAccount';
import { NavigationMixin } from 'lightning/navigation';

export default class ChildAccountLink extends NavigationMixin(LightningElement) {
    @api recordId;
    childAccountId;
    childAccountName;

    @wire(getChildAccount, { recordId: '$recordId' })
    wiredChildAcc({ data, error }) {
        if (data) {
            this.childAccountId = data.childAccountId;
            this.childAccountName = data.childAccountName;
        } else if (error) {
            console.error(error);
        }
    }

    navigateToAccount() {
        if (!this.childAccountId) return;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.childAccountId,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }
}