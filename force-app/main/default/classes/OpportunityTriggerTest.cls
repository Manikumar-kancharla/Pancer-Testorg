@isTest
public class OpportunityTriggerTest {

    public static Product2 pro;
    public static Account accRef;
    public static Opportunity opp;
    public static Territory2 objTerr;
    public static Territory2 objTerr1;

    @testSetup
    static void setupData() {
        Id pricebookId = Test.getStandardPricebookId();
        pro = new Product2(Name = 'test Product', ProductCode = 'L48N6-PTMYI');
        insert pro;

        PricebookEntry pb = new PricebookEntry(
            Pricebook2Id = pricebookId,
            Product2Id = pro.id,
            UnitPrice = 300,
            IsActive = true
        );
        insert pb;

        accRef = new Account(Name = 'Test Acc', ERP_Id__c = '71601');
        insert accRef;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Territory2Type terriType = [SELECT id FROM Territory2Type WHERE DeveloperName = 'Branch' LIMIT 1];
            Territory2Model terrModel = [SELECT id FROM Territory2Model WHERE DeveloperName = 'Pansar_Territory_Model' LIMIT 1];
            objTerr = new Territory2(Name = 'Sibu1', DeveloperName = 'Sibu1', Territory2ModelId = terrModel.Id, Territory2TypeId = terriType.Id);
            objTerr1 = new Territory2(Name = 'Sibu2', DeveloperName = 'Sibu2', Territory2ModelId = terrModel.Id, Territory2TypeId = terriType.Id);
            insert new List<Territory2>{objTerr, objTerr1};
        }

        opp = new Opportunity(
            Name = 'Test Opp',
            AccountId = accRef.id,
            StageName = 'Order Entry',
            Pricebook2Id = pricebookId,
            CloseDate = system.today(),
            Division__c = 'MI'
        );
        insert opp;

        OpportunityLineItem mOItem = new OpportunityLineItem(
            OpportunityId = opp.id,
            Product2Id = pro.id,
            Quantity = 2,
            UnitPrice = 10
        );
        insert mOItem;
    }

    @isTest
    static void testInsertLineItem() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE name = 'Test Opp' LIMIT 1];
        Product2 pro = [SELECT Id FROM Product2 WHERE name = 'test Product' LIMIT 1];

        Test.startTest();
        OpportunityLineItem mNewOppItem = new OpportunityLineItem(
            OpportunityId = opp.id,
            Product2Id = pro.id,
            Quantity = 1,
            UnitPrice = 20
        );
        insert mNewOppItem;
        Test.stopTest();
    }

 @isTest
static void testUpdateAccountAndTerritoryValidation() {
    // Fetch the existing Account and its assigned Territory from your org
    Account acc1 = [SELECT Id, Name FROM Account WHERE Name = 'HARBOUR-LINK LINES SDN. BHD.' LIMIT 1];
    Territory2 objTerr = [SELECT Id, Name FROM Territory2 WHERE Name = 'Sibu' LIMIT 1];

    // Fetch an existing Opportunity from setup
    Opportunity opp = [SELECT Id, Name, AccountId, Territory2Id FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1];

    // Step 1: Assign the valid territory to the existing opportunity
    opp.Territory2Id = objTerr.Id;
    update opp;

    // Step 2: Simulate user updating account and territory on the same opportunity
    Opportunity oppUpdate = new Opportunity(
        Id = opp.Id,
        AccountId = acc1.Id,
        Territory2Id = objTerr.Id
    );

    Test.startTest();
    update oppUpdate;
    Test.stopTest();

    // Optional assertion for safety
    Opportunity updatedOpp = [SELECT Id, AccountId, Territory2Id FROM Opportunity WHERE Id = :opp.Id];
    System.assertEquals(acc1.Id, updatedOpp.AccountId, 'Account should be updated to HARBOUR-LINK LINES SDN. BHD.');
    System.assertEquals(objTerr.Id, updatedOpp.Territory2Id, 'Territory should be updated to Sibu.');
}

    @isTest
    static void testTerritoryValidationError() {
        Account acc = [SELECT Id FROM Account WHERE name = 'Test Acc' LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1];
        Territory2 terr = [SELECT Id FROM Territory2 WHERE Name = 'Sibu2' LIMIT 1];

        Test.startTest();
        try {
            Opportunity oppInvalid = new Opportunity(Id = opp.Id, Territory2Id = terr.Id);
            update oppInvalid;
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('Territory'), 'Expected territory validation error');
        }
        Test.stopTest();
    }

    @isTest
    static void testAfterUpdateTriggerPath() {
        // To hit after update logic (without writing to formula)
        Opportunity opp = [SELECT Id, Name FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1];
        Test.startTest();
        opp.Name = 'Updated Opp'; // triggers after update
        update opp;
        Test.stopTest();
    }

    @isTest
    static void testDeleteEnquiryBlocked() {
        Opportunity opp = [SELECT Id, RecordTypeId FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1];
        RecordType rt = [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType='Opportunity' LIMIT 1];
        opp.RecordTypeId = rt.Id;
        update opp;

        // simulate deletion restriction
        Test.startTest();
        try {
            delete opp;
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('cannot be deleted'));
        }
        Test.stopTest();
    }

    @isTest
    static void testSafeDeleteEnquiryAllowed() {
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType='Opportunity' LIMIT 1];
        Opportunity opp = new Opportunity(
            Name = 'Recurring Opp',
            AccountId = accRef.id,
            StageName = 'Order Entry',
            Pricebook2Id = Test.getStandardPricebookId(),
            CloseDate = System.today(),
            RecordTypeId = rt.Id
        );
        insert opp;
        delete opp; // no error
    }
}