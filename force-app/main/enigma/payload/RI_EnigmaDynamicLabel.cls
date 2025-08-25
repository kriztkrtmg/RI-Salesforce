/**
 * @description       : DTO class for dynamicLabel data structure.
 *                      Used to return dynamic labels based on carrier configuration.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-18-2025
 **/
public with sharing class RI_EnigmaDynamicLabel {
    /**
     * @description Username label
     */
    @AuraEnabled
    public String usernameLabel { get; set; }

    /**
     * @description Username tooltip
     */
    @AuraEnabled
    public String usernameTooltip { get; set; }
    
    /**
     * @description Password label
     */
    @AuraEnabled
    public String passwordLabel { get; set; }

    /**
     * @description Password tooltip
     */
    @AuraEnabled
    public String passwordTooltip { get; set; }
    
    /**
     * @description Subcode label
     */
    @AuraEnabled
    public String subcodeLabel { get; set; }

    /**
     * @description Subcode tooltip
     */
    @AuraEnabled
    public String subcodeTooltip { get; set; }
    
    /**
     * @description List of states
     */
    @AuraEnabled
    public List<String> states { get; set; }
    
    /**
     * @description List of policy types
     */
    @AuraEnabled
    public List<String> policyTypes { get; set; }

    /**
     * @description Is default
     */
    @AuraEnabled
    public Boolean isDefault { get; set; }
    
    /**
     * @description Default constructor
     */
    public RI_EnigmaDynamicLabel() {
        this.states = new List<String>();
        this.policyTypes = new List<String>();
    }
} 