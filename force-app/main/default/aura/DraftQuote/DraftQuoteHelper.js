({
    showToast: function(type, title, message) {
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": title,
            "message": message,
            "type": type
        });
        toastEvent.fire();
    },

    handleApexError: function(response) {
        var errors = response.getError();
        if (errors && errors[0] && errors[0].message) {
            this.showToast("error", "Error", errors[0].message);
        }
        $A.get("e.force:closeQuickAction").fire();
    }
})