({
    handleRecordLoaded: function(component, event, helper) {
        var changeType = event.getParams().changeType;
        
        if (changeType === "LOADED" || changeType === "CHANGED") {
            var policyRecord = component.get("v.policyRecord");
            
            if (policyRecord) {
                var recordTypeName = '';
                var policyType = '';
                
                // Get RecordType.Name
                if (policyRecord.RecordType && policyRecord.RecordType.Name) {
                    recordTypeName = policyRecord.RecordType.Name;
                    component.set("v.recordTypeName", recordTypeName);
                }
                
                // Get Policy Type
                if (policyRecord.VRNA__Policy_Type__c) {
                    policyType = policyRecord.VRNA__Policy_Type__c;
                    component.set("v.policyType", policyType);
                }
                
                // Set coverage type flags based on record type name
                component.set("v.isPersonalLines", recordTypeName && recordTypeName.indexOf('PL') > -1);
                component.set("v.isCommercialLines", recordTypeName && recordTypeName.indexOf('CL') > -1);
                component.set("v.isPolicyLevelCoverage", policyType === 'Umbrella' || policyType === 'Excess');
            }
            
            component.set("v.isLoading", false);
        } else if (changeType === "ERROR") {
            console.error('Error loading policy record');
            component.set("v.isLoading", false);
        }
    }
})
