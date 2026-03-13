# Predefined parameters
#name of the backup policy, action group, alert, diagnostic setting, 
#and log analytics workspace are also predefined below for easy reference and modification.
SUBSCRIPTION_ID="a8fce891-6b03-4c65-845b-aa0b784eb86a"
RESOURCE_GROUP="rg-seasia-site"
VAULT_NAME="rsv-seasia-site"
LOCATION="southeastasia"
VM_NAME="vm-sitemonitor"
POLICY_NAME="DefaultPolicy"
WORKSPACE_NAME="law-seasia-waf"
DIAG_SETTING_NAME="diag-rsv-to-law"
ACTION_GROUP_NAME="ag-backup-notify"
ACTION_GROUP_SHORT="bkpnotify"
ALERT_NAME="alert-backup-complete"
EMAIL="charlychien@charlychien.blog"

#Creating Recovery Services vault
az backup vault create --name "$VAULT_NAME" --resource-group "$RESOURCE_GROUP" --location "$LOCATION" --subscription "$SUBSCRIPTION_ID"

#Passing the policy as an inline JSON string.
POLICY_JSON="{\"eTag\":null,\"id\":\"/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP/providers/Microsoft.RecoveryServices/vaults/$VAULT_NAME/backupPolicies/$POLICY_NAME\",\"location\":null,\"name\":\"$POLICY_NAME\",\"properties\":{\"backupManagementType\":\"AzureIaasVM\",\"instantRpDetails\":{\"azureBackupRgNamePrefix\":null,\"azureBackupRgNameSuffix\":null},\"instantRpRetentionRangeInDays\":2,\"policyType\":\"V1\",\"protectedItemsCount\":0,\"resourceGuardOperationRequests\":null,\"retentionPolicy\":{\"dailySchedule\":{\"retentionDuration\":{\"count\":7,\"durationType\":\"Days\"},\"retentionTimes\":[\"2026-03-12T01:00:00+00:00\"]},\"monthlySchedule\":null,\"retentionPolicyType\":\"LongTermRetentionPolicy\",\"weeklySchedule\":null,\"yearlySchedule\":null},\"schedulePolicy\":{\"hourlySchedule\":null,\"schedulePolicyType\":\"SimpleSchedulePolicy\",\"scheduleRunDays\":null,\"scheduleRunFrequency\":\"Daily\",\"scheduleRunTimes\":[\"2026-03-12T01:00:00+00:00\"],\"scheduleWeeklyFrequency\":0},\"snapshotConsistencyType\":null,\"tieringPolicy\":null,\"timeZone\":\"UTC\"},\"resourceGroup\":\"$RESOURCE_GROUP\",\"tags\":null,\"type\":\"Microsoft.RecoveryServices/vaults/backupPolicies\"}"
az backup policy set --vault-name "$VAULT_NAME" --resource-group "$RESOURCE_GROUP" --subscription "$SUBSCRIPTION_ID" --policy "$POLICY_JSON"

#Enable backup for vm
az backup protection enable-for-vm --vault-name "$VAULT_NAME" --resource-group "$RESOURCE_GROUP" --vm "$VM_NAME" --policy-name "$POLICY_NAME" --subscription "$SUBSCRIPTION_ID"

#Configure diagnostic logs to Log Analytics workspace
az monitor diagnostic-settings create --name "$DIAG_SETTING_NAME" --resource "/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP/providers/Microsoft.RecoveryServices/vaults/$VAULT_NAME" --workspace "/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP/providers/Microsoft.OperationalInsights/workspaces/$WORKSPACE_NAME" --logs "[{\"categoryGroup\":\"allLogs\",\"enabled\":true}]" --subscription "$SUBSCRIPTION_ID"

#check available metrics for the vault, then create the action group and alert. (BackupHealthEvent & RestoreHealthEvent)
az monitor metrics list-definitions --resource "/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP/providers/Microsoft.RecoveryServices/vaults/$VAULT_NAME" --subscription "$SUBSCRIPTION_ID" --query "[].{name:name.value, displayName:name.localizedValue}" -o table

#create an action group for email notification, then set up a metric alert on BackupHealthEvent.
az monitor action-group create --name "$ACTION_GROUP_NAME" --resource-group "$RESOURCE_GROUP" --short-name "$ACTION_GROUP_SHORT" --action email backup-email "$EMAIL" --subscription "$SUBSCRIPTION_ID"

#Action group created. Now creating the metric alert.
az monitor metrics alert create --name "$ALERT_NAME" --resource-group "$RESOURCE_GROUP" --scopes "/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP/providers/Microsoft.RecoveryServices/vaults/$VAULT_NAME" --condition "count BackupHealthEvent >= 1" --window-size 1h --evaluation-frequency 15m --action "/subscriptions/${SUBSCRIPTION_ID^^}/resourceGroups/$RESOURCE_GROUP/providers/microsoft.insights/actionGroups/$ACTION_GROUP_NAME" --description "Alert when VM backup completes for $VAULT_NAME" --severity 3 --subscription "$SUBSCRIPTION_ID"

