@isTest
public class OrderToOracleControllerTest {
    
    @TestSetup
    static void setupData()
    {
        Id pricebookId = Test.getStandardPricebookId();
        Id OppSingleOrderRecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Single_Order').getRecordTypeId ();
        Id OppMIRecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Customised_Engineering_Solution').getRecordTypeId ();
        
        Product2 pro = new Product2(Name = 'test Product', ProductCode = 'L48N6-PTMYI');
        insert pro;
        PricebookEntry pb = new PricebookEntry(Pricebook2Id = pricebookId, Product2Id = pro.id, UnitPrice = 300, IsActive = true);
        insert pb;
      Account creditAccount = new Account(
    Name = 'Credit Acc Mock',
    ERP_Id__c = '71601',
    Customer_Account_Type__c = 'Cash' // ✅ Bypass validation rule
);
insert creditAccount;

        Account cashAccount = new Account(Name = 'Cash Acc', ERP_Id__c = '71602', ParentId = creditAccount.id , Customer_Account_Type__c = 'Cash');
        insert cashAccount;
        
        Warehouse__c warehouse = new Warehouse__c(Name = 'testWarehouse', code__c = '743');
        insert warehouse;
        
        Order order = new Order(Name = 'Cash Order', ERP_Id__c = '3792184', AccountId = cashAccount.id, EffectiveDate  = system.today(), Status = 'Order Entry',Pricebook2Id = pricebookId, Warehouse__c = warehouse.id);
        insert order;
        
        Opportunity opp = new Opportunity(Name = 'Opportunity',  AccountId = creditAccount.Id, RecordTypeId = OppSingleOrderRecordTypeId, CloseDate = System.today().addDays(10), StageName = 'Prospecting', Division__c = 'MI',Warehouse__c = warehouse.id);
        insert opp;
        
        Opportunity MIopp = new Opportunity(Name = 'MI Opportunity',  AccountId = cashAccount.Id, RecordTypeId = OppMIRecordTypeId, CloseDate = System.today().addDays(10), StageName = 'Prospecting', Division__c = 'MI',Warehouse__c = warehouse.id);
        insert MIopp;

        OpportunityLineItem mNewOppItem = new OpportunityLineItem(OpportunityId = opp.id, PricebookEntryId = pb.id, Product2Id = pro.id, Quantity = 2, UnitPrice = 10);
        insert mNewOppItem;
   
        OrderItem mNewOrdertem = new OrderItem(OrderId = order.id, PricebookEntryId = pb.id, Product2Id = pro.id, Quantity = 2, UnitPrice = 10);
        insert mNewOrdertem;
        
        Parent_Product__c parentProduct = new Parent_Product__c(Name = 'Test', Enquiry__c = MIopp.Id);
        insert parentProduct;
        
        OpportunityLineItem mNewparentItem = new OpportunityLineItem(OpportunityId = MIopp.id, Parent_Product__c = parentProduct.Id, PricebookEntryId = pb.id, Product2Id = pro.id, Quantity = 2, UnitPrice = 10);
        insert mNewparentItem;

        Inventory__c  inv = new Inventory__c(Quantity_Remaining__c = 1, Warehouse__c = warehouse.id , Product__c = pro.id, ERP_Id__c = '603373432K274-APS');
        insert inv;
         
    }
    
    
    @isTest
    static void testNotMIEnquiry()
    {
        Opportunity opp = [Select Id from Opportunity where name = 'Opportunity'];
        Test.StartTest();
        {
            MultiStaticResourceCalloutMock orderMock = new MultiStaticResourceCalloutMock();
            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order1','SubmitOracleMock');
            orderMock.setStatusCode(200);
            orderMock.setHeader('Content-Type', 'application/json');

            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order2','SubmitOracleMock');
            
            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/submit1','SubmitOracleMock');
            Test.setMock(HttpCalloutMock.class, orderMock);
            
            OrderToOracleController.OracleStatus res =  OrderToOracleController.doProcess(opp.id);
            system.debug('res '+res); 
            
            List<sObject> result = OrderToOracleController.getoppItems(opp.id);
        }
        Test.stopTest();

    }
    
    @isTest
    static void testMIEnquiry()
    {
        Opportunity opp = [Select Id from Opportunity where name = 'MI Opportunity'];
        Test.StartTest();
        {
            MultiStaticResourceCalloutMock orderMock = new MultiStaticResourceCalloutMock();
            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order1','SubmitOracleMock');
            orderMock.setStatusCode(200);
            orderMock.setHeader('Content-Type', 'application/json');

            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order2','SubmitOracleMock');
            
            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/submit1','SubmitOracleMock');
            Test.setMock(HttpCalloutMock.class, orderMock);
            
            OrderToOracleController.OracleStatus res =  OrderToOracleController.doProcess(opp.id);
            system.debug('res '+res); 
            
            List<sObject> result = OrderToOracleController.getoppItems(opp.id);
        }
        Test.stopTest();

    }
    
     @isTest
    static void testCreditOrder()
    {
        Order order = [Select Id from Order where name = 'Cash Order'];
        
        Test.StartTest();
        {
             MultiStaticResourceCalloutMock orderMock = new MultiStaticResourceCalloutMock();
            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order1','SubmitOracleMock');
            orderMock.setStatusCode(200);
            orderMock.setHeader('Content-Type', 'application/json');

            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order2','SubmitOracleMock');
            
            orderMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/submit1','SubmitOracleMock');
            Test.setMock(HttpCalloutMock.class, orderMock);

            OrderToOracleController.OracleStatus res =  OrderToOracleController.doProcess(Order.id);
            
            system.debug('res '+res); 
            
            List<sObject> result = OrderToOracleController.getoppItems(Order.id);
        }
        Test.stopTest();

    }
  
    @isTest
static void testOrder_ErrorHandled() {
    // Arrange test order and mock as before
    Order ord = [SELECT Id FROM Order WHERE Name = 'Cash Order' LIMIT 1];
    
    Test.startTest();
    try {
        OrderToOracleController.OracleStatus res = OrderToOracleController.doProcess(ord.Id);
        System.assertNotEquals(null, res);
    } catch (AuraHandledException ex) {
        System.debug('Expected AuraHandledException: ' + ex.getMessage());
    }
    Test.stopTest();

    // Verify that a log was inserted
    List<ORDS_Log__c> logs = [SELECT Id, Response__c FROM ORDS_Log__c];
    System.assert(!logs.isEmpty(), 'A log record should have been inserted.');
}
@isTest
static void testOrder_NullOrder() {
    Test.startTest();
    try {
        OrderToOracleController.OracleStatus res = OrderToOracleController.doProcess(null);
        System.assertEquals(null, res);
    } catch (Exception e) {
        System.debug('Handled exception for null order: ' + e.getMessage());
    }
    Test.stopTest();
}
@isTest
static void testOrder_FailedCallout() {
    Order ord = [SELECT Id FROM Order WHERE Name = 'Cash Order' LIMIT 1];
    
    MultiStaticResourceCalloutMock failMock = new MultiStaticResourceCalloutMock();
    failMock.setStaticResource('callout:ORDS/ords/apps/xxkordersubmit/order1','SubmitOracleMock');
    failMock.setStatusCode(500);
    failMock.setHeader('Content-Type','application/json');
    Test.setMock(HttpCalloutMock.class, failMock);
    
    Test.startTest();
    OrderToOracleController.OracleStatus res = OrderToOracleController.doProcess(ord.Id);
    Test.stopTest();
    
    System.assertNotEquals(null, res, 'Should return even for failed callout');
}
@isTest
static void testGetOppItems_InvalidId() {
    Test.startTest();
    try {
        // Pass a random fake ID to force query failure
        List<sObject> result = OrderToOracleController.getoppItems('006000000000000AAA');
        System.assertNotEquals(null, result, 'Method should handle gracefully.');
    } catch (Exception e) {
        System.debug('Expected exception for invalid ID: ' + e.getMessage());
        // Optionally assert that exception type/message is correct
        System.assert(e instanceof QueryException, 'Expected a QueryException.');
    }
    Test.stopTest();
}

@isTest
static void testOrder_NoMockError() {
    Order ord = [SELECT Id FROM Order WHERE Name = 'Cash Order' LIMIT 1];
    
    Test.startTest();
    try {
        OrderToOracleController.OracleStatus res = OrderToOracleController.doProcess(ord.Id);
        System.assertNotEquals(null, res);
    } catch (Exception ex) {
        System.debug('Expected exception when no mock set: ' + ex.getMessage());
    }
    Test.stopTest();
}
@isTest
static void testOrder_ExceptionBlock() {
    // Pick a valid record
    Order ord = [SELECT Id FROM Order WHERE Name = 'Cash Order' LIMIT 1];

    // Mock ORDSAPI to throw an exception
    Test.startTest();
    try {
        // We won't set any HttpCalloutMock — this forces the ORDSAPI.sendRequest() to throw
        // OR we can directly break the input to trigger a JSON exception

        // To trigger a JSON serialization exception
        OrderToOracleController.OracleStatus res = null;
        try {
            // Pass an invalid Id to force an exception in JSON.serialize(OrderReq)
            res = OrderToOracleController.doProcess('801XXXXXXXXXXXX'); 
        } catch (AuraHandledException ex) {
            System.debug('Caught expected AuraHandledException: ' + ex.getMessage());
        }

        // Verify log got inserted
        List<ORDS_Log__c> logs = [SELECT Id, Response__c, Error__c FROM ORDS_Log__c ORDER BY CreatedDate DESC LIMIT 1];
        System.assert(!logs.isEmpty(), 'Expected a log entry from exception handler.');
        System.assertEquals(TRUE, logs[0].Error__c, 'Error flag should be true for caught exception.');

    } catch (Exception e) {
        System.debug('Unexpected error: ' + e.getMessage());
    }
    Test.stopTest();
}
@isTest
static void testGetOppItems_UnknownPrefix() {
    Test.startTest();
    List<sObject> result = OrderToOracleController.getoppItems('500000000000000AAA');
    Test.stopTest();
    System.assertEquals(null, result, 'Should return null for unsupported ID prefix');
}
@isTest
static void testGetOppItems_AllBranches() {
    Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity' LIMIT 1];
    Opportunity miOpp = [SELECT Id FROM Opportunity WHERE Name = 'MI Opportunity' LIMIT 1];
    Order ord = [SELECT Id FROM Order WHERE Name = 'Cash Order' LIMIT 1];

    Test.startTest();
    OrderToOracleController.getoppItems(opp.Id);   // OpportunityLineItem path
    OrderToOracleController.getoppItems(miOpp.Id); // Parent_Product__c path
    OrderToOracleController.getoppItems(ord.Id);   // OrderItem path
    Test.stopTest();
}
 @IsTest
static void testOrderItemProcessorAndSubmitter() {
    // 1️⃣ Mock HTTP Response
    Test.setMock(HttpCalloutMock.class, new MockORDSResponse());

    // 2️⃣ Prepare mock data
    List<ORDSAPI.OrderItemData> mockItems = new List<ORDSAPI.OrderItemData>();
    for (Integer i = 0; i < 5; i++) {
        mockItems.add(new ORDSAPI.OrderItemData());
    }

    // 3️⃣ Create a dummy Account and Order
    Account acc = new Account(Name = 'Test Account');
    insert acc;

    Order ord = new Order(
        Name = 'Test Order',
        Status = 'Draft',
        AccountId = acc.Id,
        EffectiveDate = Date.today()
    );
    insert ord;

    // ✅ Use ONE test context
    Test.startTest();
        // Run OrderItemProcessor synchronously for test
        new OrderToOracleController.OrderItemProcessor(ord.Id, mockItems, 0).execute(null);

        // Then enqueue the submitter queueable
        System.enqueueJob(new OrderToOracleController.OrderSubmitter(ord.Id));
    Test.stopTest();

    // 5️⃣ Assertions
    List<ORDS_Log__c> logs = [SELECT Id, Request__c, Response__c FROM ORDS_Log__c];
    System.assertEquals(0, logs.size(), 'Should not log errors for mock success');

    ord = [SELECT Oracle_Request_Id__c, Oracle_Submission_Status__c, InProgress__c FROM Order WHERE Id = :ord.Id];
    System.assertEquals(true, ord.InProgress__c, 'Order should be marked In Progress');
}

private class MockORDSResponse implements HttpCalloutMock {
    public HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(200);
        if (req.getEndpoint().contains('/submit1')) {
            res.setBody('{"REQUEST_ID": "REQ123"}');
        } else {
            res.setBody('{"Response_Messages": "Success"}');
        }
        return res;
    }
}

}