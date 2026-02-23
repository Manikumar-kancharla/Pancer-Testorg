({
    doInit: function(component, event, helper) {
        console.log('doInit');
        var recordId = component.get("v.recordId");
        component.set("v.showSpinner", true);

        // UPDATED: Detect if this is the "Draft Quote" quick action (hardcoded for simplicity; can use URL params for production)
        var actionType = component.get("v.actionType");
        if (actionType === "Draft Quote") {
            component.set("v.isDraftMode", true);
        }

        /*var action = component.get("c.validateQuote");
        action.setParams({ oppId: recordId });*/
     
         var action = component.get("c.validateQuote");

        // ✅ Pass isDraft flag to Apex to skip validation for Draft Quotes
        action.setParams({ 
            oppId: recordId,
            isDraft: component.get("v.isDraftMode") || false
        });

        action.setCallback(this, function(response) {
            component.set("v.showSpinner", false);
            var state = response.getState();
            if (state === "SUCCESS") {
                var quoteWrapper = response.getReturnValue();
                component.set("v.quoteId", quoteWrapper.quoteId);
                component.set("v.opp", quoteWrapper.opp);
 // ✅ THIS LINE FIXES THE UI
    component.set(
        "v.Customer_Account_Type__c",
        quoteWrapper.opp.Account.Customer_Account_Type__c
    );
                component.set(
    "v.isCashAccount",
    quoteWrapper.opp.Account.Customer_Account_Type__c === 'Cash'
);

                // load contact info
                var query = "SELECT Id, Sold_To_Contact_ID__c, Sold_To_Contact_Name__c, Sold_To_Contact_ERPID__c FROM Opportunity WHERE Id = '" + recordId + "'";
                var action2 = component.get("c.search");
                action2.setParams({
                    q: query,
                    sObjectType: "Contact",
                    iconName: "standard:contact",
                    title: "Sold_To_Contact_Name__c",
                    subtitle: "Sold_To_Contact_ERPID__c",
                    selectedIds: null
                });

                action2.setCallback(this, function(resp) {
                    component.set("v.showSpinner", false);
                    var state2 = resp.getState();
                    if (state2 === "SUCCESS") {
                        var contact = resp.getReturnValue();
                        if (contact.length > 0 && typeof contact[0].id !== 'undefined') {
                            component.set("v.contactId", contact[0].id);
                            component.set("v.selectedContact", contact);
                        }
                    } else if (state2 === "ERROR") {
                        var errors = resp.getError();
                        if (errors && errors[0] && errors[0].message) {
                            helper.showToast("error", "Error", errors[0].message);
                            $A.get('e.force:refreshView').fire();
                            $A.get("e.force:closeQuickAction").fire();
                        }
                    }
                });
                $A.enqueueAction(action2);
            } else if (state === "ERROR") {
                var errors = response.getError();
                if (errors && errors[0] && errors[0].message) {
                    helper.showToast("error", "Error", errors[0].message);
                    $A.get('e.force:refreshView').fire();
                    $A.get("e.force:closeQuickAction").fire();
                }
            }
        });
        $A.enqueueAction(action);
    },

    // NEW: Handler for Draft Mode Checkbox Change
    handleDraftModeChange: function(component, event) {
        var isDraft = event.getSource().get("v.value");
        component.set("v.isDraftMode", isDraft);
        console.log('Draft Mode Enabled: ' + isDraft);
    },
    

    inputChanged: function(component, event, helper) {
        let fieldName = event.getSource().get("v.fieldName");
        let value = event.getSource().get("v.value");
        let searchTerm = event.getParam('searchTerm');
        var record = component.get("v.simpleRecord");

        if (fieldName != null && typeof searchTerm == 'undefined') {
            // enable/disable "Other" text fields
            if (value == "Other") {
                if (fieldName == "Price_Validity__c") component.find("PriceValidityOther").set("v.disabled", false);
                else if (fieldName == "Delivery2__c") component.find("DeliveryOther").set("v.disabled", false);
                else if (fieldName == "Payment_Method__c") component.find("PaymentMethodOther").set("v.disabled", false);
                else if (fieldName == "Warranty_Period__c") component.find("WarrantyPeriodOther").set("v.disabled", false);
            } else {
                if (fieldName == "Price_Validity__c") component.find("PriceValidityOther").set("v.disabled", true);
                else if (fieldName == "Delivery2__c") component.find("DeliveryOther").set("v.disabled", true);
                else if (fieldName == "Payment_Method__c") component.find("PaymentMethodOther").set("v.disabled", true);
                else if (fieldName == "Warranty_Period__c") component.find("WarrantyPeriodOther").set("v.disabled", true);
            }
        } else if (typeof searchTerm != 'undefined') {
            var query = "SELECT Id, Name, ERP_Id__c FROM Contact WHERE Id IN (SELECT ContactId FROM AccountContactRelation WHERE AccountId = '" + record.AccountId +
                "') AND ERP_Id__c != null AND (Name LIKE '%" + searchTerm + "%' OR ERP_Id__c LIKE '%" + searchTerm + "%') LIMIT 10";

            var action = component.get("c.search");
            action.setParams({
                q: query,
                sObjectType: "Contact",
                iconName: "standard:contact",
                title: "Name",
                subtitle: "ERP_Id__c",
                selectedIds: null
            });

            action.setCallback(this, function(response) {
                component.set("v.showSpinner", false);
                var state = response.getState();
                if (state === "SUCCESS") {
                    component.find("lookupChild").setSearchResults(response.getReturnValue());
                } else if (state === "ERROR") {
                    var errors = response.getError();
                    if (errors && errors[0] && errors[0].message) {
                        helper.showToast("error", "Error", errors[0].message);
                        $A.get('e.force:refreshView').fire();
                        $A.get("e.force:closeQuickAction").fire();
                    }
                }
            });
            $A.enqueueAction(action);
        }
    },

    handleSelectionChange: function(component, event, helper) {
        let contactId = event.getParams();
        if (typeof contactId[0] !== "undefined") {
            component.set("v.contactId", contactId[0]);
        }
    },

    handleCheckboxChange: function(component, event, helper) {
        let fieldName = event.getSource().get("v.name");
        let value = event.getSource().get("v.checked");
        let selectedOptions = component.get("v.selectedOptions") || {};
        selectedOptions[fieldName] = value;
        component.set("v.selectedOptions", selectedOptions);
        console.log('selectedOptions => ', JSON.stringify(selectedOptions));
    },

    // UPDATED: Pass isDraftMode to Apex
    createQuoteAction: function(component, event, helper) {
        event.preventDefault();
        var quote = {};
        var record = component.get("v.simpleRecord");
        var eventFields = event.getParam("fields");

        quote.ContactId = component.get("v.contactId");
        quote.Contact_Name__c = eventFields["Contact_Name__c"];
        quote.Phone = eventFields["Phone"];
        quote.Fax = eventFields["Fax"];
        quote.Customer_Ref_No__c = eventFields["Customer_Ref_No__c"];
        quote.BillingStreet = eventFields["BillingStreet"];
        quote.BillingCity = eventFields["BillingCity"];
        quote.BillingState = eventFields["BillingState"];
        quote.BillingPostalCode = eventFields["BillingPostalCode"];
        quote.BillingCountry = eventFields["BillingCountry"];
        quote.Description = eventFields["Description"];
        // NEW: Include Draft_Quote__c from form
        quote.Draft_Quote__c = eventFields["Draft_Quote__c"];

        quote.Price_Validity__c = record.Price_Validity__c;
        quote.Price_Validity_Other__c = record.Price_Validity_Other__c;
        quote.Delivery2__c = record.Delivery2__c;
        quote.Delivery_Other__c = record.Delivery_Other__c;
        quote.Payment_Method__c = record.Payment_Method__c;
        quote.Payment_Method_Other__c = record.Payment_Method_Other__c;
        quote.Warranty_Period__c = record.Warranty_Period__c;
        quote.Warranty_Period_Other__c = record.Warranty_Period_Other__c;

        var recordId = component.get("v.recordId");
        component.set("v.showSpinner", true);

        var action = component.get("c.createQuote");
        action.setParams({
            oppId: recordId,
            qt: quote,
            options: component.get("v.selectedOptions"),
            // NEW: Pass draft mode flag
            isDraft: component.get("v.isDraftMode")
        });

        action.setCallback(this, function(response) {
            component.set("v.showSpinner", false);
            var state = response.getState();
            if (state === "SUCCESS") {
                var toastMsg = component.get("v.isDraftMode") ? "Draft Quote created for preview." : "Quote created.";
                helper.showToast("success", "Success", toastMsg);
                $A.get('e.force:refreshView').fire();
                $A.get("e.force:closeQuickAction").fire();
            } else if (state === "ERROR") {
                var errors = response.getError();
                if (errors && errors[0] && errors[0].message) {
                    helper.showToast("error", "Error", errors[0].message);
                    $A.get('e.force:refreshView').fire();
                    $A.get("e.force:closeQuickAction").fire();
                }
            }
        });
        $A.enqueueAction(action);
    }
})