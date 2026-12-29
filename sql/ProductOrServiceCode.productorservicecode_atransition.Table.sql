SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [ProductOrServiceCode].[productorservicecode_atransition](
	[contract_transaction_unique_key] [varchar](154) NOT NULL,
	[productorservicecode] [varchar](4) NULL,
	[product_or_service_code_description] [varchar](255) NOT NULL CONSTRAINT [df_atransition_description] DEFAULT (''),
	[signeddate] [datetime2](7) NULL,
	[last_modified_date] [datetime2](7) NULL, --earliest last_modified seen with this description
	[PlatformPortfolio] [varchar](30) NULL,
	[latest_last_modified_date] [datetime2](7) NULL, --latest last_modified seen with this description (added 2026-12-24)
	--One row per transaction and PSC description, so description changes are kept
	--(added 2026-12-24 with the duplicate cleanup; see
	--"2026-12-24 Deduplicate productorservicecode_atransition.sql"). A blank
	--description is stored as ''.
	CONSTRAINT [pk_productorservicecode_atransition] PRIMARY KEY CLUSTERED ([contract_transaction_unique_key], [product_or_service_code_description])
) ON [PRIMARY]
GO
ALTER TABLE [ProductOrServiceCode].[productorservicecode_atransition]  WITH CHECK ADD FOREIGN KEY([PlatformPortfolio])
REFERENCES [ProductOrServiceCode].[PlatformPortfolio] ([PlatformPortfolio])
GO
