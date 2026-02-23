@isTest
public class OrderAccountDetailsControllerTest {

    @isTest
    static void testGetChildAccount_NoOpportunity() {

        Account acc = new Account(
            Name = 'Test Parent'
        );
        insert acc;

        // Must include Division__c for Order
        Order ord = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Division__c = 'MI'       
        );
        insert ord;

        OrderAccountDetailsController.ChildAccWrapper result =
            OrderAccountDetailsController.getChildAccount(ord.Id);

        System.assertEquals(null, result.childAccountId);
        System.assertEquals('—', result.childAccountName);
    }
}