@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts' )
public class RI_TaskComplianceAuditBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    
    private static final String TASK_RT_DEVNAME_COMMERCIAL_AUTO = 'Compliance_Audit_Trucking';
    private static final String TASK_RT_DEVNAME_COMMERCIAL = 'Compliance_Audit_Commercial';
    private static final String TASK_RT_DEVNAME_PERSONAL_AUTO = 'Compliance_Audit_Personal_Auto';
    private static final String TASK_RT_DEVNAME_PERSONAL_HOME = 'Compliance_Audit_Personal_Homeowners';
    
    private static final Map<String, RecordTypeInfo> TASK_RT_DEVNAME_TO_RTI = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName();

    private static final Map<String, Id> POLICY_INSURANCE_TYPE_TO_RTID = new Map<String, Id>{
        'Personal Auto' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_AUTO).getRecordTypeId(),
        'Homeowners' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
        'Business Automobile' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_COMMERCIAL_AUTO).getRecordTypeId(),
        'Renters' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
        'Condo' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
        'Condominium' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
        'Dwelling Fire' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
		'Commercial' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_COMMERCIAL).getRecordTypeId()
    };  
    
	public Database.QueryLocator start(Database.BatchableContext batchableContext){
		String query = 'SELECT Id, OwnerId, WhatId FROM Task WHERE Owner.Name = \'Compliance Team\' AND WhatId != null AND Status != \'Completed\'';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Task> tasks){
        
        Map<Id, VRNA__Policy__c> policyMaps = new Map<Id, VRNA__Policy__c>();
                
        List<Id> recordIds = new List<Id>();
        
        List<Task> tasksToUpdate = new List<Task>();
        
        for (Task task : tasks){
            recordIds.add(task.WhatId);
        }
        
        if(!recordIds.isEmpty()){
            policyMaps = new Map<Id, VRNA__Policy__c>([SELECT Id, Name, VRNA__Policy_Type__c FROM VRNA__Policy__c WHERE Id IN :recordIds]);
        }
        
        for (Task task : tasks){
            Id accountManagerId = null;
            if(!policyMaps.isEmpty()){
                VRNA__Policy__c policy = policyMaps.get(task.WhatId);
                if(policy != null){
                    if(policy.VRNA__Policy_Type__c != null){
                        System.debug('policies:' + policy.VRNA__Policy_Type__c);
                        if(POLICY_INSURANCE_TYPE_TO_RTID.get(policy.VRNA__Policy_Type__c) != null){
                            task.RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get(policy.VRNA__Policy_Type__c);
                            tasksToUpdate.add(task);
                        } else if(getCLCoverages().contains(policy.VRNA__Policy_Type__c)){
                                                    System.debug('comm:' + policy.VRNA__Policy_Type__c);

                            task.RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get('Commercial');
                                                                                System.debug('comm: id' +  POLICY_INSURANCE_TYPE_TO_RTID.get('Commercial'));

                            tasksToUpdate.add(task);
                        }
                    }
                }
            }
        }
        
        if(!tasksToUpdate.isEmpty()){
                                                                System.debug('tasksToUpdate:' + tasksToUpdate);

            List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);

            Logger.info('RI_TaskComplianceAuditBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();       
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_TaskComplianceAuditBatch Batch completed');
        Logger.saveLog();
    }
    
    private List<String> getCLCoverages(){
        return new List<String>{'Accident',
        'Accidental Death & Dismemberment',
        'Accountants Professional',
        'Agriculture Liability',
        'Agriculture Package',
        'Agriculture Property',
        'Agriculture Scheduled & Unscheduled Personal Property',
        'Architects Professional',
        'Aviation',
        'Boiler And Machinery',
        'Boiler And Machinery Small Business Policy',
        'BOP Liability',
        'BOP Property',
        'Business Owners',
        'Commercial Articles',
        'Commercial Cyber And Privacy Liability',
        'Commercial FireCommercial Inland Marine',
        'Commercial Multi-Line',
        'Commercial Package',
        'Commercial Property',
        'Commercial Umbrella',
        'Computers',
        'Contractor\'s Equipment Floater',
        'Crime',
        'Crop-Hail',
        'Crop Revenue',
        'Directors And Officers',
        'Electronic Data Processing',
        'Employers Liability',
        'Employment Practices Liability',
        'Equine Liability',
        'ERISA Bond',
        'Errors And Omissions',
        'Excess Liability',
        'Fiduciary',
        'Financial Institution Bond',
        'Fine Arts',
        'Garage And Dealers',
        'General Liability',
        'Glass',
        'Identity Theft',
        'Installation / Builders Risk',
        'Insurance Agents',
        'Internet Liability',
        'Joint Apprentice Training Committee',
        'Kidnap & Ransom',
        'Labor Organization Bond',
        'Lawyers Professional',
        'Liquor Liability',
        'Livestock Mortality',
        'Media Professional',
        'Medical Professional Liability',
        'Miscellaneous Professional Liability',
        'Motor Carrier',
        'Motor Truck Cargo',
        'MPCI',
        'Municipal Fiduciary Liability',
        'Non Profit Directors & Officers',
        'Ocean MarineOpen Cargo',
        'Physicians And Surgeons',
        'Pollution Liability',
        'Professional Liability',
        'Railroad Protective Liability',
        'Scheduled Property',
        'Signs',
        'Small Farm/Ranch',
        'Social Media',
        'Special Event',
        'Special Multi-Peril',
        'Surety',
        'Transportation',
        'Truckers',
        'Trustee Fiduciary Liability',
        'Union Liability',
        'Valuable Papers',
        'Wind Policies',
        'Workplace Violence',
        'Yacht',
        'Worker\'s Compensation',
        'Artisans',
        'Personal & Premises Liability',
        'Term Life',
        'Animal Liability',
        'Contractors Special Liability',
        'Garage Keepers Legal Liability',
        'Occupational Accident',
        'Owners & Contractors',
        'Physical Damage'
        };
    }
}