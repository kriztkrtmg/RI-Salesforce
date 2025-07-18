public with sharing class RI_EventController {
    /**
     * @description Get picklist values for Event Type field
     * @return List of picklist values with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getEventTypePicklistValues() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        Schema.DescribeFieldResult fieldResult = Event.Type.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry f : ple) {
            options.add(new Map<String, String>{ 'label' => f.getLabel(), 'value' => f.getValue() });
        }
        return options;
    }

    /**
     * @description Get picklist values for Event ShowAs field
     * @return List of picklist values with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getEventShowAsPicklistValues() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        Schema.DescribeFieldResult fieldResult = Event.ShowAs.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry f : ple) {
            options.add(new Map<String, String>{ 'label' => f.getLabel(), 'value' => f.getValue() });
        }
        return options;
    }

    @AuraEnabled
    public static void createEvent(Map<String, Object> eventData) {
        try {
            Event newEvent = new Event();

            // Map the event data to the Event object
            if (eventData.containsKey('Subject')) {
                newEvent.Subject = (String) eventData.get('Subject');
            }

            if (eventData.containsKey('Type')) {
                newEvent.Type = (String) eventData.get('Type');
            }

            if (eventData.containsKey('ShowAs')) {
                newEvent.ShowAs = (String) eventData.get('ShowAs');
            }

            if (eventData.containsKey('StartDateTime')) {
                String startDateTimeStr = (String) eventData.get('StartDateTime');
                if (String.isNotBlank(startDateTimeStr)) {
                    newEvent.StartDateTime = Datetime.valueOf(startDateTimeStr.replace('T', ' '));
                }
            }

            if (eventData.containsKey('EndDateTime')) {
                String endDateTimeStr = (String) eventData.get('EndDateTime');
                if (String.isNotBlank(endDateTimeStr)) {
                    newEvent.EndDateTime = Datetime.valueOf(endDateTimeStr.replace('T', ' '));
                }
            }

            if (eventData.containsKey('Location')) {
                newEvent.Location = (String) eventData.get('Location');
            }

            if (eventData.containsKey('Description')) {
                newEvent.Description = (String) eventData.get('Description');
            }

            if (eventData.containsKey('WhatId')) {
                newEvent.WhatId = (String) eventData.get('WhatId');
            }

            // Set default values if not provided
            if (newEvent.StartDateTime == null) {
                newEvent.StartDateTime = Datetime.now();
            }

            if (newEvent.EndDateTime == null) {
                newEvent.EndDateTime = newEvent.StartDateTime.addHours(1);
            }

            if (newEvent.ShowAs == null) {
                newEvent.ShowAs = 'Busy';
            }

            insert newEvent;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating event: ' + e.getMessage());
        }
    }
}
