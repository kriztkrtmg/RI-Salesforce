public without sharing class RI_EmailFolderDto{
	@AuraEnabled
	public String name { get; set; }
	@AuraEnabled
	public Id id { get; set; }

	public RI_EmailFolderDto(Id id,String name){
		this.id = id;
		this.name = name;
	}
}