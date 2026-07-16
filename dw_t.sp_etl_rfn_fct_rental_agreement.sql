/****** Object:  StoredProcedure [dw_t].[sp_etl_rfn_fct_rental_agreement]    Script Date: 7/16/2026 1:55:46 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


--exec [dw_t].[sp_etl_rfn_fct_rental_agreement] 0,1103
ALTER PROCEDURE [dw_t].[sp_etl_rfn_fct_rental_agreement] @vadfjobid NVARCHAR(50),
                                                  @vcfgid int = 0 ,
                                                  @result    INT = 0 output
AS
    DECLARE @updatedrowcnt INT = 0;
    DECLARE @insertedrowcnt INT = 0;
    DECLARE @verrormessage NVARCHAR(2000)
    DECLARE @vrowcnt INT
    DECLARE @mainlogname VARCHAR(50) = 'rfn_load_fct_rental_agreement'
    DECLARE @childlogname VARCHAR(50) = 'fct_rental_agreement'
    DECLARE @mainlogid INT

  BEGIN try
      DECLARE @landrowcnt INT = 0;
    DECLARE @initialrowcount INT = 0;
    DECLARE @endrowcount INT = 0;

      EXEC @mainlogid = [dw_ctrl].[Sp_process_log_update]
        'I',
        @mainlogname,
        @childlogname,
        NULL,
        @vadfjobid,
        'Processing',
        'Processing',
        0,
        0,
        0,
        0,
        0,
        0,
		@vcfgid

      SELECT @landrowcnt = Count(*)
      FROM   [dw_clarify_raw].[sa_table_x_rental_agreement]
      WHERE  prcss_ind_flg = 'L'
	  
    SELECT @initialrowcount = Count(*)
    FROM   dw_t.fct_rental_agreement
	
      IF ( @landrowcnt > 0 )
        BEGIN
            IF Object_id(N'tempdb..#fctrentalagreement') IS NOT NULL
              BEGIN
                  DROP TABLE #fctrentalagreement
              END

            SELECT TOP (0) [rental_agreement_code], CONVERT(NVARCHAR(10), N'') AS mergeaction
            INTO   #fctrentalagreement
            FROM   dw_t.fct_rental_agreement

            MERGE dw_t.fct_rental_agreement AS [dest]
            using (		
					SELECT [objid]					[rental_agreement_code]
						  ,[x_status]				[status_desc]
						  ,[x_terms_cond]			[terms_desc]
						  ,[x_quoted_rate]			[quoted_rate_amt]
						  ,[x_product_type]			[product_type_name]
						  ,[x_create_dt]			[created_date]
						  ,[x_update_dt]			[updated_date]
						  ,[x_agreement_dt]			[agreement_date]
						  ,[x_rental_agr2site]		[clarify_household_src_code]
						  ,[x_rental_agr2contact]	[person_src_code]						  			
						  ,[x_rental_agr2case]		[case_src_code]
						  ,[x_rental_agr2contract]  [contract_src_code]
					  FROM [dw_clarify_raw].[sa_table_x_rental_agreement]
					WHERE  prcss_ind_flg = 'L'
				   ) AS [src]
            ON dest.[rental_agreement_code] = [src].[rental_agreement_code]
            WHEN matched THEN
              UPDATE SET  dest.[rental_agreement_code]		= src.[rental_agreement_code]	
                         ,dest.[status_desc]				= src.[status_desc]
                         ,dest.[terms_desc]					= src.[terms_desc]
                         ,dest.[quoted_rate_amt]			= src.[quoted_rate_amt]
                         ,dest.[product_type_name]			= src.[product_type_name]
                         ,dest.[created_date]				= src.[created_date]
						 ,dest.[updated_date]				= src.[updated_date]
                         ,dest.[agreement_date]				= src.[agreement_date]
                         ,dest.[clarify_household_src_code]	= src.[clarify_household_src_code]
                         ,dest.[person_src_code]			= src.[person_src_code]			
                         ,dest.[case_src_code]				= src.[case_src_code]
                         ,dest.[contract_src_code]			= src.[contract_src_code]                         
                         ,dest.[last_processed_dttm]		= Getutcdate()
            WHEN NOT matched BY target THEN
              INSERT ( [rental_agreement_code]	
                      ,[status_desc]
                      ,[terms_desc]
                      ,[quoted_rate_amt]
				      ,[product_type_name]
				      ,[created_date]
					  ,[updated_date]
                      ,[agreement_date]
                      ,[clarify_household_src_code]
                      ,[person_src_code]			
                      ,[case_src_code]
                      ,[contract_src_code]           
                      ,[last_processed_dttm]                       				   
                     )
              VALUES ( 
					   src.[rental_agreement_code]	
				      ,src.[status_desc]
				      ,src.[terms_desc]
				      ,src.[quoted_rate_amt]
				      ,src.[product_type_name]
				      ,src.[created_date]
					  ,src.[updated_date]
				      ,src.[agreement_date]
				      ,src.[clarify_household_src_code]
				      ,src.[person_src_code]			
				      ,src.[case_src_code]
				      ,src.[contract_src_code]         
					  ,Getutcdate()		
					 )
            output inserted.[rental_agreement_code], $action
            INTO #fctrentalagreement;

            SELECT @insertedrowcnt = Sum(CASE
                                           WHEN mergeaction = 'insert' THEN 1
                                           ELSE 0
                                         END),
                   @updatedrowcnt = Sum(CASE
                                          WHEN mergeaction = 'update' THEN 1
                                          ELSE 0
                                        END)
            FROM   #fctrentalagreement

            IF Object_id(N'tempdb..#fctrentalagreement') IS NOT NULL
              BEGIN
                  DROP TABLE #fctrentalagreement
              END
        END
		
		SELECT @endrowcount = Count(*)
		FROM   dw_t.fct_rental_agreement

      EXEC @mainlogid = [dw_ctrl].[Sp_process_log_update]
      	 'U'
		,@mainlogname
		,@childlogname
		,@mainlogid
		,@vadfjobid
		,'Completed'
		,'Completed'
		,@landrowcnt
		,@insertedrowcnt
		,@updatedrowcnt
		,0
		,@initialrowcount
		,@endrowcount
		,@vcfgid


  END try

  BEGIN catch
      IF Object_id(N'tempdb..#fctrentalagreement') IS NOT NULL
        BEGIN
            DROP TABLE #fctrentalagreement
        END

      SET @result = -1;
      SET @verrormessage = Concat ('Error - ', Error_number(), ': ',
                           Error_message());

      EXEC @mainlogid = [dw_ctrl].[Sp_process_log_update]
        'U',
        @mainlogname,
        @childlogname,
        @mainlogid,
        @vadfjobid,
        'Failed',
        @verrormessage,
        0,
        0,
        0,
        0,
        0,
        0,
		@vcfgid
  END catch;

    RETURN 
