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
    public String usernameLabel;

    /**
     * @description Username tooltip
     */
    @AuraEnabled
    public String usernameTooltip;
    
    /**
     * @description Password label
     */
    @AuraEnabled
    public String passwordLabel;

    /**
     * @description Password tooltip
     */
    @AuraEnabled
    public String passwordTooltip;
    
    /**
     * @description Subcode label
     */
    @AuraEnabled
    public String subcodeLabel;

    /**
     * @description Subcode tooltip
     */
    @AuraEnabled
    public String subcodeTooltip;
    
    /**
     * @description List of states
     */
    @AuraEnabled
    public List<String> states;
    
    /**
     * @description List of policy types
     */
    @AuraEnabled
    public List<String> policyTypes;
    
    /**
     * @description Default constructor
     */
    public RI_EnigmaDynamicLabel() {
        this.states = new List<String>();
        this.policyTypes = new List<String>();
    }
} 