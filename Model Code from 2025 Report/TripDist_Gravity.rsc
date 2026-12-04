Macro "GravityDist" (out_path, vtm_map, dist_coeffs, fric_facs, forecast, period, base)

	RunMacro("TCB Init")
	
	om4 = OpenMap(vtm_map, { })
	link_layer_info = GetLayerInfo("VT Region Links")
	main_path = SplitPath(dist_coeffs)
	input_dir = main_path[1] + main_path[2]
    taz_layer_info = GetLayerInfo("Vermont TAZs")

	if forecast = 0 then do

		if base = 2010 then do 
			SetMapNetworkFileName(om4, input_dir + "2010modelnet.net")
			end
		else do
			SetMapNetworkFileName(om4, input_dir + "2020modelnet.net")
			end
		
		//Generate the shortest tt path matrix
		Opts = null
		if base = 2010 then do 
			Opts.Input.Network = input_dir + "2010modelnet.net"
			end
		else do
			Opts.Input.Network = input_dir + "2020modelnet.net"
			end
		Opts.Input.[Origin Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Origin Set", "Select * where Centroid = 1"}
		Opts.Input.[Destination Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Destination Set", "Select * where Centroid = 1"}
		Opts.Input.[Via Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes"}
		Opts.Field.Minimize = "FF_Time"
		Opts.Field.Nodes = "[VT Region Nodes].ID"
		Opts.Flag = {}
		Opts.Output.[Output Matrix].Label = "Shortest tt Path"
		Opts.Output.[Output Matrix].Compression = 1
		if base = 2010 then do 
			Opts.Output.[Output Matrix].[File Name] = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			Opts.Output.[Output Matrix].[File Name] = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end


		ret_value_spmat = RunMacro("TCB Run Procedure", "TCSPMAT", Opts, &Ret)

		//Add 3 additional cores to SPMAT.mtx, including Final Shortest Paths, which will be the Impedance Matrix

		Opts = null
		if base = 2010 then do 
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end
		Opts.Input.[New Core] = "Terminal Times - Origin"
		ret_value_nc1 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "Terminal Times - Destination"
		ret_value_nc2 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "Final Shortest TTs"
		ret_value_nc3 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		//Add indices back to the TAZ IDs, based on Area Types (Area Type of "2" is Urban; Area Type of "3" is Rural; Area Type of "0" is External Far; Area_Type of "1" is External Near)

		if base = 2010 then do 
			mat_path = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			mat_path = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end

		Opts = null
		Opts.Input.[Current Matrix] = mat_path
		Opts.Input.[Index Type] = "Both"
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * Where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "TAZ IDs"
		ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts, &Ret)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External", "Select * where Area_Type = 0"}
		Opts.Output.[New Index] = "External Far TAZ IDs"
		ret_value_ind2 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External", "Select * where Area_Type < 2"}
		Opts.Output.[New Index] = "External TAZ IDs"
		ret_value_ind3 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Urban", "Select * where Area_Type = 2"}
		Opts.Output.[New Index] = "Internal Urban TAZ IDs"
		ret_value_ind4 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Rural", "Select * where Area_Type = 3"}
		Opts.Output.[New Index] = "Internal Rural TAZ IDs"
		ret_value_ind5 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Rural", "Select * where Area_Type > 1"}
		Opts.Output.[New Index] = "Internal TAZ IDs"
		ret_value_ind6 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		//Add indices to the external Group to prohibit certain E-E trips that won't go through Vermont
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group A", "Select * where Dist_Group = 'A'"}
		Opts.Output.[New Index] = "External Group A"
		ret_value_ind7 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group B", "Select * where Dist_Group = 'B'"}
		Opts.Output.[New Index] = "External Group B"
		ret_value_ind8 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group C", "Select * where Dist_Group = 'C'"}
		Opts.Output.[New Index] = "External Group C"
		ret_value_ind9 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group D", "Select * where Dist_Group = 'D'"}
		Opts.Output.[New Index] = "External Group D"
		ret_value_ind10 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group E", "Select * where Dist_Group = 'E'"}
		Opts.Output.[New Index] = "External Group E"
		ret_value_ind11 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		//And a final index to use later in the Gravity Model macro
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_Lyr_ID"}
		Opts.Output.[New Index] = "TAZ Layer IDs"
		ret_value_ind12 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		//Get a handle on the matrix to use in the CreateMatrixCurrencies functions
		spmat_handle = OpenMatrix(mat_path, )

		//Get currencies on the matrix to use in the FillMatrix function
		urb_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "Internal Urban TAZ IDs", "TAZ IDs",)
		urb_dest_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "Internal Urban TAZ IDs",)
		rural_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "Internal Rural TAZ IDs", "TAZ IDs",)
		rural_dest_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "Internal Rural TAZ IDs",)
		ext_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External TAZ IDs", "TAZ IDs",)
		ext_dest_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "External TAZ IDs",)
		extfar_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Far TAZ IDs", "Internal TAZ IDs",)

		//Terminal times (extra travel time at origin or destination, for idling, parking, walking, etc.)
		urban_term_origin = 1.00
		urban_term_dest = 2.00
		rural_term_both = 0.50
		ext_term_both = 0.00

		//Fill in the terminal times at origin and destination, separately for urban, rural, and external TAZs
		FillMatrix(rural_origin_tazids_mc_array.[Terminal Times - Origin],,,{"Copy", rural_term_both},)
		FillMatrix(urb_origin_tazids_mc_array.[Terminal Times - Origin],,,{"Copy", urban_term_origin},)
		FillMatrix(ext_origin_tazids_mc_array.[Terminal Times - Origin],,,{"Copy", ext_term_both},)
		FillMatrix(rural_dest_tazids_mc_array.[Terminal Times - Destination],,,{"Copy", rural_term_both},)
		FillMatrix(urb_dest_tazids_mc_array.[Terminal Times - Destination],,,{"Copy", urban_term_dest},)
		FillMatrix(ext_dest_tazids_mc_array.[Terminal Times - Destination],,,{"Copy", ext_term_both},)

		//Then sum the original tts and the terminal times, to get the final shortest TTs
		tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "TAZ IDs", )
		tazids_mc_array.[Final Shortest TTs] :=  tazids_mc_array.[FF_Time] + tazids_mc_array.[Terminal Times - Origin] + tazids_mc_array.[Terminal Times - Destination]

		//Then fill in intrazonal travel times
		Opts = null
		Opts.Input.[Matrix Currency] = tazids_mc_array.[Final Shortest TTs]
		Opts.Global.Factor = 1
		Opts.Global.Neighbors = 2
		Opts.Global.Operation = 1
		Opts.Global.[Treat Missing] = 1
		ret_value_intra = RunMacro("TCB Run Procedure", "Intrazonal", Opts)

        //Add a dummy matrix for the calculation of external-far K_factors
		Opts = null
		if base = 2010 then do 
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end
		Opts.Input.[New Core] = "K_Factor Dummy"
		ret_value_dumcore = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Add a matrix of external-far K_factors for HBO
		Opts = null
		if base = 2010 then do 
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end
		Opts.Input.[New Core] = "HBO K_Factors"
		ret_value_kfachbo = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Add a matrix of external-far K_factors for NHB
		Opts = null
		if base = 2010 then do 
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end
		Opts.Input.[New Core] = "NHB K_Factors"
		ret_value_kfacnhb = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Add a matrix of external-far K_factors for TRUCK
		Opts = null
		if base = 2010 then do 
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_2010\\SPMAT.mtx"
			end
		else do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_Update_2022\\SPMAT.mtx"
			end
		Opts.Input.[New Core] = "TRUCK K_Factors"
		ret_value_kfactruck = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Load vectors of the K_factors from the TAZ table
		if base = 2010 then do 
			k_fac_vecs = GetDataVectors(taz_layer_info[11] + "|", {"[TAZ ID]", "HBO_EF_Attract2010","NHB_EF_Attract2010","MAN2009"}, {{"Sort Order", {{"[TAZ ID]","Ascending"}}}, {"Column Based", "True"}})
			end
		else do
			k_fac_vecs = GetDataVectors(taz_layer_info[11] + "|", {"[TAZ ID]", "HBO_EF_Attract2022","NHB_EF_Attract2022","MAN2022"}, {{"Sort Order", {{"[TAZ ID]","Ascending"}}}, {"Column Based", "True"}})
			end
        
        //Fill the dummy matrix with 1s
        mckfdum = CreateMatrixCurrency(spmat_handle, "K_Factor Dummy",,,)
        mckfdum := 1
        
        //Fill the K_factor matrix cores with a vector multiplication of the columns in the dummy matrix by the K_factors in the TAZ layer table
        mcnhbkf = CreateMatrixCurrency(spmat_handle, "NHB K_Factors",,,)
        mchbokf = CreateMatrixCurrency(spmat_handle, "HBO K_Factors",,,)
        mctruckkf = CreateMatrixCurrency(spmat_handle, "TRUCK K_Factors",,,)
        mcnhbkf := nz(mckfdum * k_fac_vecs[3])
        mchbokf := nz(mckfdum * k_fac_vecs[2])
        mctruckkf := nz(mckfdum * k_fac_vecs[4])
        
		//Make all E-E intrazonal cells have a very high tt and a very low k factor - the Model doesn't include intrazonal travel outside of Vermont
        no_trips_tt = 10000
        no_trips_k = 0.0001
		ext_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External TAZ IDs", "External TAZ IDs",)
		FillMatrix(ext_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, {{"Diagonal", "Yes"}})
        FillMatrix(ext_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, {{"Diagonal", "Yes"}})
        FillMatrix(ext_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, {{"Diagonal", "Yes"}})
        FillMatrix(ext_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, {{"Diagonal", "Yes"}})
		
		//Make prohibited E-E cells (routes that don't go through Vermont) null for impedance and k factors
		ext_AB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group B",)
		ext_AC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group C",)
		ext_AE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group E",)
		ext_BA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group A",)
		ext_BD_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group D",)
		ext_BE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group E",)
		ext_CA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group A",)
		ext_CD_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group D",)
		ext_CE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group E",)
		ext_DB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group B",)
		ext_DC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group C",)
		ext_DE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group E",)
		ext_EB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group B",)
		ext_EC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group C",)
		ext_ED_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group D",)
		ext_EA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group A",)
		ext_AA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group A",)
		ext_BB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group B",)
		ext_CC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group C",)
		ext_DD_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group D",)
		ext_EE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group E",)
        
		FillMatrix(ext_AB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_AC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_AE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BD_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CD_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_ED_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_AA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DD_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
        
        FillMatrix(ext_AB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BD_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CD_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_ED_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DD_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
        
        FillMatrix(ext_AB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BD_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CD_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_ED_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DD_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
        
        FillMatrix(ext_AB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BD_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CD_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_ED_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DD_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		
		//Open Gravity Model Coefficients Table and read the columns into arrays
		dist_coeffs_view = OpenTable("GravityCoefficient", "FFB", {dist_coeffs})
		purpose = GetDataVector(dist_coeffs_view + "|", "Purpose", {{"Missing as Zero", "False"}})
		method  = GetDataVector(dist_coeffs_view + "|", "Method", {{"Missing as Zero", "False"}})
		constraint = GetDataVector(dist_coeffs_view + "|", "Constraint", {{"Missing as Zero", "False"}})
		acoeff  = GetDataVector(dist_coeffs_view + "|", "a", {{"Missing as Zero", "False"}})
		bcoeff  = GetDataVector(dist_coeffs_view + "|", "b", {{"Missing as Zero", "False"}})
		ccoeff  = GetDataVector(dist_coeffs_view + "|", "c", {{"Missing as Zero", "False"}})
		iterations  = GetDataVector(dist_coeffs_view + "|", "Iterations", {{"Missing as Zero", "False"}})
		convergence  = GetDataVector(dist_coeffs_view + "|", "Convergence", {{"Missing as Zero", "False"}})
		min_friction = GetDataVector(dist_coeffs_view + "|", "Min_Friction", {{"Missing as Zero", "False"}})

		purpose_array = VectorToArray(purpose)
		method_array = VectorToArray(method)
		constraint_array = VectorToArray(constraint)
		acoeff_array = VectorToArray(acoeff)
		bcoeff_array = VectorToArray(bcoeff)
		ccoeff_array = VectorToArray(ccoeff)
		iterations_array = VectorToArray(iterations)
		convergence_array = VectorToArray(convergence)
		min_friction_array = VectorToArray(min_friction)

		taz_layer_info = GetLayerInfo("Vermont TAZs")

		tazlyrids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ Layer IDs", "TAZ Layer IDs", )
        
        original_mc_array = CreateMatrixCurrencies(spmat_handle, "Origin", "Destination", )

		//Run trip distribution using the Gravity Model Macro
		if base = 2010 then do 
        	vw_set = RunMacro("TCB Create View Set", out_path + "\\Base_Year_2010\\balanced_trip_table2010.bin", "balanced_trip_table")
			end
		else do
        	vw_set = RunMacro("TCB Create View Set", out_path + "\\Base_Year_Update_2022\\balanced_trip_table2022.bin", "balanced_trip_table")
			end
        {vw, set} = SplitString(vw_set)
        expr_fld = CreateExpression("balanced_trip_table", "_ID", "Centroid_Node_ID", {{"Type", "Integer"}, {"Width", 12}})
        vec = GetDataVector(vw_set, expr_fld,)
        SetDataVector(vw_set, "ID", vec,)
        DestroyExpression(GetFieldFullSpec(vw, expr_fld))
        
        Opts = null
		if base = 2010 then do 
			Opts.Input.[PA View Set] = {out_path + "\\Base_Year_2010\\balanced_trip_table2010.bin", "balanced_trip_table"}
			Opts.Input.[FF Matrix Currencies] = { , , , , , , , , , , , }
			Opts.Input.[Imp Matrix Currencies] = {{out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}}
			Opts.Input.[FF Tables] = { , , , , , {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}}
			Opts.Input.[KF Matrix Currencies] = { , , , , , , , , , {out_path + "\\Base_Year_2010\\SPMAT.mtx", "HBO K_Factors", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "NHB K_Factors", "Origin", "Destination"}, {out_path + "\\Base_Year_2010\\SPMAT.mtx", "TRUCK K_Factors", "Origin", "Destination"}}

			Opts.Global.[Constraint Type] = constraint_array
			Opts.Global.[Purpose Names] = purpose_array
			Opts.Global.Iterations = iterations_array
			Opts.Global.Convergence = convergence_array
			Opts.Global.[Fric Factor Type] = method_array
			Opts.Global.[A List] = acoeff_array
			Opts.Global.[B List] = bcoeff_array
			Opts.Global.[C List] = ccoeff_array
			Opts.Global.[Minimum Friction Value] = min_friction_array

			//Specify the field names from the balanced trip table
			Opts.Field.[Prod Fields] = {"[HBO_SD_P]", "[HBSHOP_SD_P]", "[HBW_SD_P]", "[NHB_SD_P]", "[TRUCK_P]", "[HBO_LD_P]", "[HBSHOP_LD_P]", "[HBW_LD_P]", "[NHB_LD_P]", "[HBO_EF_P]", "[NHB_EF_P]", "[TRUCK_EF_P]"}
			Opts.Field.[Attr Fields] = {"[HBO_SD_A]", "[HBSHOP_SD_A]", "[HBW_SD_A]", "[NHB_SD_A]", "[TRUCK_A]", "[HBO_LD_A]", "[HBSHOP_LD_A]", "[HBW_LD_A]", "[NHB_LD_A]", "[HBO_EF_A]", "[NHB_EF_A]", "[TRUCK_EF_A]"}
			//Specify the field names from the friction factor table
			Opts.Field.[FF Table Fields] = { , , , , , "[HBO_LD]", "[HBSHOP_LD]", "[HBW_LD]", "[NHB_LD]", "[HBO_EF]", "[NHB_EF]", "[TRUCK_EF]"}
			Opts.Field.[FF Table Times] = {, , , , , "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t"}

			Opts.Output.[Output Matrix].Label = "Gravity Matrix"
			Opts.Output.[Output Matrix].[File Name] = out_path + "\\Base_Year_2010\\Gravity_Raw.mtx"

			end

		else do
			Opts.Input.[PA View Set] = {out_path + "\\Base_Year_Update_2022\\balanced_trip_table2022.bin", "balanced_trip_table"}
			Opts.Input.[FF Matrix Currencies] = { , , , , , , , , , , , }
			Opts.Input.[Imp Matrix Currencies] = {{out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "Final Shortest TTs", "Origin", "Destination"}}
			Opts.Input.[FF Tables] = { , , , , , {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}}
			Opts.Input.[KF Matrix Currencies] = { , , , , , , , , , {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "HBO K_Factors", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "NHB K_Factors", "Origin", "Destination"}, {out_path + "\\Base_Year_Update_2022\\SPMAT.mtx", "TRUCK K_Factors", "Origin", "Destination"}}

			Opts.Global.[Constraint Type] = constraint_array
			Opts.Global.[Purpose Names] = purpose_array
			Opts.Global.Iterations = iterations_array
			Opts.Global.Convergence = convergence_array
			Opts.Global.[Fric Factor Type] = method_array
			Opts.Global.[A List] = acoeff_array
			Opts.Global.[B List] = bcoeff_array
			Opts.Global.[C List] = ccoeff_array
			Opts.Global.[Minimum Friction Value] = min_friction_array

			//Specify the field names from the balanced trip table
			Opts.Field.[Prod Fields] = {"[HBO_SD_P]", "[HBSHOP_SD_P]", "[HBW_SD_P]", "[NHB_SD_P]", "[TRUCK_P]", "[HBO_LD_P]", "[HBSHOP_LD_P]", "[HBW_LD_P]", "[NHB_LD_P]", "[HBO_EF_P]", "[NHB_EF_P]", "[TRUCK_EF_P]"}
			Opts.Field.[Attr Fields] = {"[HBO_SD_A]", "[HBSHOP_SD_A]", "[HBW_SD_A]", "[NHB_SD_A]", "[TRUCK_A]", "[HBO_LD_A]", "[HBSHOP_LD_A]", "[HBW_LD_A]", "[NHB_LD_A]", "[HBO_EF_A]", "[NHB_EF_A]", "[TRUCK_EF_A]"}
			//Specify the field names from the friction factor table
			Opts.Field.[FF Table Fields] = { , , , , , "[HBO_LD]", "[HBSHOP_LD]", "[HBW_LD]", "[NHB_LD]", "[HBO_EF]", "[NHB_EF]", "[TRUCK_EF]"}
			Opts.Field.[FF Table Times] = {, , , , , "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t"}

			Opts.Output.[Output Matrix].Label = "Gravity Matrix"
			Opts.Output.[Output Matrix].[File Name] = out_path + "\\Base_Year_Update_2022\\Gravity_Raw.mtx"
			end
        
		ret_value_grav = RunMacro("TCB Run Procedure", "Gravity", Opts, &Ret)

        //Close everything and void Options
        maps = GetMapNames()
        for i = 1 to maps.length do
            CloseMap(maps[i])
            end

        vws = GetViewNames()
        for i = 1 to vws.length do
            CloseView(vws[i])
            end
            
        Opts = null
		
		end
		
	else do
		
		by = 2010
		fy = by + period
		fy_str = R2S(fy)
		
		if period = 5 then do 
			fy_outpath = out_path + "\\" + "Update_Year_2015"
			end
		else if period = 9 then do
			fy_outpath = out_path + "\\" + "Update_Year_2019"
			end
		else do
			fy_outpath = out_path + "\\" + "Forecast_Year_" + R2S(fy)
			end

		//Activate a new network with the links that will have been constructed by fy
		if fy < 2020 then do
			SetMapNetworkFileName(om7, input_dir + "2015modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2015modelnet.net")
			fynet = input_dir + "2015modelnet.net"
			end
		if fy >= 2020 and fy < 2025 then do
			SetMapNetworkFileName(om7, input_dir + "2020modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2020modelnet.net")
			fynet = input_dir + "2020modelnet.net"
			end
		if fy >= 2025 and fy < 2035 then do
			SetMapNetworkFileName(om7, input_dir + "2025modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2025modelnet.net")
			fynet = input_dir + "2025modelnet.net"
			end
		if fy >= 2035 and fy < 2045 then do
			SetMapNetworkFileName(om7, input_dir + "2035modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2035modelnet.net")
			fynet = input_dir + "2035modelnet.net"
			end
		if fy >= 2045 then do
			SetMapNetworkFileName(om7, input_dir + "2045modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2045modelnet.net")
			fynet = input_dir + "2045modelnet.net"
			end

		spmat_path = fy_outpath + "\\SPMAT" + fy_str + ".mtx"
	
		//Generate the shortest tt path matrix
		link_layer_info = GetLayerInfo("VT Region Links")

		Opts = null
		Opts.Input.Network = fynet
		Opts.Input.[Origin Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Selection", "Select * where Centroid = 1"}
		Opts.Input.[Destination Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Selection", "Select * where Centroid = 1"}
		Opts.Input.[Via Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes"}
		Opts.Field.Minimize = "FF_Time"
		Opts.Field.Nodes = "[VT Region Nodes].ID"
		Opts.Flag = {}
		Opts.Output.[Output Matrix].Label = "Shortest tt Path"
		Opts.Output.[Output Matrix].Compression = 1
		Opts.Output.[Output Matrix].[File Name] = spmat_path

		ret_value_spmat = RunMacro("TCB Run Procedure", "TCSPMAT", Opts, &Ret)

		//Add 3 additional cores to SPMAT.mtx, including Final Shortest Paths, which will be the Impedance Matrix 
		Opts = null
		Opts.Input.[Input Matrix] = spmat_path

		Opts.Input.[New Core] = "Terminal Times - Origin"
		ret_value_nc1 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "Terminal Times - Destination"
		ret_value_nc2 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "Final Shortest TTs"
		ret_value_nc3 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		//Add indices back to the TAZ IDs, based on Area Types (Area Type of "2" is Urban; Area Type of "3" is Rural; Area Type of "0" is External Far; Area_Type of "1" is External Near)
		Opts = null
		Opts.Input.[Current Matrix] = spmat_path
		Opts.Input.[Index Type] = "Both"

		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "TAZ IDs"
		ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External", "Select * where Area_Type = 0"}
		Opts.Output.[New Index] = "External Far TAZ IDs"
		ret_value_ind2 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External", "Select * where Area_Type < 2"}
		Opts.Output.[New Index] = "External TAZ IDs"
		ret_value_ind2 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Urban", "Select * where Area_Type = 2"}
		Opts.Output.[New Index] = "Internal Urban TAZ IDs"
		ret_value_ind3 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Rural", "Select * where Area_Type = 3"}
		Opts.Output.[New Index] = "Internal Rural TAZ IDs"
		ret_value_ind4 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Internal", "Select * where Area_Type > 1"}
		Opts.Output.[New Index] = "Internal TAZ IDs"
		ret_value_ind4 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		//Add indices to the external Group to prohibit certain E-E trips that won't go through Vermont
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group A", "Select * where Dist_Group = 'A'"}
		Opts.Output.[New Index] = "External Group A"
		ret_value_ind5 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group B", "Select * where Dist_Group = 'B'"}
		Opts.Output.[New Index] = "External Group B"
		ret_value_ind6 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group C", "Select * where Dist_Group = 'C'"}
		Opts.Output.[New Index] = "External Group C"
		ret_value_ind7 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group D", "Select * where Dist_Group = 'D'"}
		Opts.Output.[New Index] = "External Group D"
		ret_value_ind8 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External Group E", "Select * where Dist_Group = 'E'"}
		Opts.Output.[New Index] = "External Group E"
		ret_value_ind9 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		//And a final index to use later in the Gravity Model macro
		Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_Lyr_ID"}
		Opts.Output.[New Index] = "TAZ Layer IDs"
		ret_value_ind5 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		//Get a handle on the current matrix (to use in the CreateMatrixCurrencies function)
		spmat_handle = OpenMatrix(spmat_path, )

		//Get currencies on the current matrix (to use in the FillMatrix function)
		urb_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "Internal Urban TAZ IDs", "TAZ IDs",)
		urb_dest_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "Internal Urban TAZ IDs",)
		rural_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "Internal Rural TAZ IDs", "TAZ IDs",)
		rural_dest_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "Internal Rural TAZ IDs",)
		ext_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External TAZ IDs", "TAZ IDs",)
		ext_dest_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "External TAZ IDs",)
		extfar_origin_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Far TAZ IDs", "Internal TAZ IDs",)

		//Terminal times (extra travel time at origin or destination, for idling, parking, walking, etc.)
		urban_term_origin = 1.00
		urban_term_dest = 2.00
		rural_term_both = 0.50
		ext_term_both = 0.00

		//Fill in the terminal times at origin and destination, separately for urban, rural, and external TAZs
		FillMatrix(rural_origin_tazids_mc_array.[Terminal Times - Origin],,,{"Copy", rural_term_both},)
		FillMatrix(urb_origin_tazids_mc_array.[Terminal Times - Origin],,,{"Copy", urban_term_origin},)
		FillMatrix(ext_origin_tazids_mc_array.[Terminal Times - Origin],,,{"Copy", ext_term_both},)
		FillMatrix(rural_dest_tazids_mc_array.[Terminal Times - Destination],,,{"Copy", rural_term_both},)
		FillMatrix(urb_dest_tazids_mc_array.[Terminal Times - Destination],,,{"Copy", urban_term_dest},)
		FillMatrix(ext_dest_tazids_mc_array.[Terminal Times - Destination],,,{"Copy", ext_term_both},)

		//Then sum the original tts and the terminal times, to get the final shortest TTs
		tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ IDs", "TAZ IDs",)
        
		tazids_mc_array.[Final Shortest TTs] :=  tazids_mc_array.[FF_Time] + tazids_mc_array.[Terminal Times - Origin] + tazids_mc_array.[Terminal Times - Destination]

		//Then fill in intrazonal travel times
		Opts = null
		Opts.Input.[Matrix Currency] = tazids_mc_array.[Final Shortest TTs]
		Opts.Global.Factor = 1
		Opts.Global.Neighbors = 2
		Opts.Global.Operation = 1
		Opts.Global.[Treat Missing] = 1
		ret_value_intra = RunMacro("TCB Run Procedure", "Intrazonal", Opts)
        
        //Add a dummy matrix for the calculation of external-far K_factors
		Opts = null
		Opts.Input.[Input Matrix] = fy_outpath + "\\SPMAT" + fy_str + ".mtx"
		Opts.Input.[New Core] = "K_Factor Dummy"
		ret_value_dumcore = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Add a matrix of external-far K_factors for HBO
		Opts = null
		Opts.Input.[Input Matrix] = fy_outpath + "\\SPMAT" + fy_str + ".mtx"
		Opts.Input.[New Core] = "HBO K_Factors"
		ret_value_kfachbo = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Add a matrix of external-far K_factors for NHB
		Opts = null
		Opts.Input.[Input Matrix] = fy_outpath + "\\SPMAT" + fy_str + ".mtx"
		Opts.Input.[New Core] = "NHB K_Factors"
		ret_value_kfacnhb = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Add a matrix of external-far K_factors for TRUCK
		Opts = null
		Opts.Input.[Input Matrix] = fy_outpath + "\\SPMAT" + fy_str + ".mtx"
		Opts.Input.[New Core] = "TRUCK K_Factors"
		ret_value_kfactruck = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        
        //Load vectors of the K_factors from the TAZ table
        k_fac_vecs = GetDataVectors(taz_layer_info[11] + "|", {"[TAZ ID]",  "HBO_EF_AttractFY", "NHB_EF_AttractFY", "MANFY"}, {{"Sort Order", {{"[TAZ ID]","Ascending"}}}, {"Column Based", "True"}})

        //Fill the dummy matrix with 1s
        mcfydum = CreateMatrixCurrency(spmat_handle, "K_Factor Dummy",,,)
        mcfydum := 1
        
        //Fill the K_factor matrix cores with a vector multiplication of the columns in the dummy matrix by the K_factors from the TAZ layer table
        mcnhbkf = CreateMatrixCurrency(spmat_handle, "NHB K_Factors",,,)
        mchbokf = CreateMatrixCurrency(spmat_handle, "HBO K_Factors",,,)
        mctruckkf = CreateMatrixCurrency(spmat_handle, "TRUCK K_Factors",,,)
        mcnhbkf := nz(mcfydum * k_fac_vecs[3])
        mchbokf := nz(mcfydum * k_fac_vecs[2])
        mctruckkf := nz(mcfydum * k_fac_vecs[4])
        
		//Make all E-E intrazonal cells have a very high tt and a very low k factor - the Model doesn't include intrazonal travel outside of Vermont
        no_trips_tt = 10000
        no_trips_k = 0.0001
		ext_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External TAZ IDs", "External TAZ IDs",)
		FillMatrix(ext_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, {{"Diagonal", "Yes"}})
        FillMatrix(ext_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, {{"Diagonal", "Yes"}})
        FillMatrix(ext_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, {{"Diagonal", "Yes"}})
        FillMatrix(ext_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, {{"Diagonal", "Yes"}})
		
        //Make prohibited E-E cells (routes that don't go through Vermont) null for impedance and k factors
		ext_AB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group B",)
		ext_AC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group C",)
		ext_AE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group E",)
		ext_BA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group A",)
		ext_BD_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group D",)
		ext_BE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group E",)
		ext_CA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group A",)
		ext_CD_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group D",)
		ext_CE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group E",)
		ext_DB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group B",)
		ext_DC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group C",)
		ext_DE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group E",)
		ext_EB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group B",)
		ext_EC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group C",)
		ext_ED_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group D",)
		ext_EA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group A",)
		ext_AA_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group A", "External Group A",)
		ext_BB_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group B", "External Group B",)
		ext_CC_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group C", "External Group C",)
		ext_DD_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group D", "External Group D",)
		ext_EE_tazids_mc_array = CreateMatrixCurrencies(spmat_handle, "External Group E", "External Group E",)
        
		FillMatrix(ext_AB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_AC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_AE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BD_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CD_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_ED_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_AA_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_BB_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_CC_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_DD_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
		FillMatrix(ext_EE_tazids_mc_array.[Final Shortest TTs],,,{"Copy", no_trips_tt}, )
        
        FillMatrix(ext_AB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BD_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CD_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_ED_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AA_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BB_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CC_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DD_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EE_tazids_mc_array.[HBO K_Factors],,,{"Copy", no_trips_k}, )
        
        FillMatrix(ext_AB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BD_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CD_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_ED_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AA_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BB_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CC_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DD_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EE_tazids_mc_array.[NHB K_Factors],,,{"Copy", no_trips_k}, )
        
        FillMatrix(ext_AB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BD_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CD_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_ED_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_AA_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_BB_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_CC_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_DD_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )
		FillMatrix(ext_EE_tazids_mc_array.[TRUCK K_Factors],,,{"Copy", no_trips_k}, )

		//Open Gravity Model Coefficients Table and read the columns into arrays
		dist_coeffs_view = OpenTable("GravityCoefficient", "FFB", {dist_coeffs})
		purpose = GetDataVector(dist_coeffs_view + "|", "Purpose", {{"Missing as Zero", "False"}})
		method  = GetDataVector(dist_coeffs_view + "|", "Method", {{"Missing as Zero", "False"}})
		constraint = GetDataVector(dist_coeffs_view + "|", "Constraint", {{"Missing as Zero", "False"}})
		acoeff  = GetDataVector(dist_coeffs_view + "|", "a", {{"Missing as Zero", "False"}})
		bcoeff  = GetDataVector(dist_coeffs_view + "|", "b", {{"Missing as Zero", "False"}})
		ccoeff  = GetDataVector(dist_coeffs_view + "|", "c", {{"Missing as Zero", "False"}})
		iterations  = GetDataVector(dist_coeffs_view + "|", "Iterations", {{"Missing as Zero", "False"}})
		convergence  = GetDataVector(dist_coeffs_view + "|", "Convergence", {{"Missing as Zero", "False"}})
		min_friction = GetDataVector(dist_coeffs_view + "|", "Min_Friction", {{"Missing as Zero", "False"}})

		purpose_array = VectorToArray(purpose)
		method_array = VectorToArray(method)
		constraint_array = VectorToArray(constraint)
		acoeff_array = VectorToArray(acoeff)
		bcoeff_array = VectorToArray(bcoeff)
		ccoeff_array = VectorToArray(ccoeff)
		iterations_array = VectorToArray(iterations)
		convergence_array = VectorToArray(convergence)
		min_friction_array = VectorToArray(min_friction)

		taz_layer_info = GetLayerInfo("Vermont TAZs")

		tazlyrids_mc_array = CreateMatrixCurrencies(spmat_handle, "TAZ Layer IDs", "TAZ Layer IDs", )
        
        original_mc_array = CreateMatrixCurrencies(spmat_handle, "Origin", "Destination", )

		//Run trip distribution using the Gravity Model
        vw_set = RunMacro("TCB Create View Set", fy_outpath + "\\balanced_trip_table" + R2S(fy) + ".bin", "balanced_trip_tablefy")

        {vw, set} = SplitString(vw_set)
        expr_fld = CreateExpression("balanced_trip_tablefy", "_ID", "Centroid_Node_ID", {{"Type", "Integer"}, {"Width", 12}})
        vec = GetDataVector(vw_set, expr_fld,)
        SetDataVector(vw_set, "ID", vec,)
        DestroyExpression(GetFieldFullSpec(vw, expr_fld))
        
        Opts = null
		Opts.Input.[PA View Set] = {fy_outpath + "\\balanced_trip_table" + R2S(fy) + ".bin", "balanced_trip_tablefy"}
		Opts.Input.[FF Matrix Currencies] = { , , , , , , , , , , , }
        Opts.Input.[KF Matrix Currencies] = { , , , , , , , , , {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "HBO K_Factors", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "NHB K_Factors", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "TRUCK K_Factors", "Origin", "Destination"}}
        Opts.Input.[FF Tables] = { , , , , , {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}, {fric_facs}}
        Opts.Input.[Imp Matrix Currencies] = {{fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}, {fy_outpath + "\\SPMAT" + fy_str + ".mtx", "Final Shortest TTs", "Origin", "Destination"}}
		Opts.Global.[Constraint Type] = constraint_array
		Opts.Global.[Purpose Names] = purpose_array
		Opts.Global.Iterations = iterations_array
		Opts.Global.Convergence = convergence_array
		Opts.Global.[Fric Factor Type] = method_array
		Opts.Global.[A List] = acoeff_array
		Opts.Global.[B List] = bcoeff_array
		Opts.Global.[C List] = ccoeff_array
        Opts.Global.[Minimum Friction Value] = min_friction_array
        Opts.Field.[Prod Fields] = {"HBO_SD_PFY", "HBSHOP_SD_PFY", "HBW_SD_PFY", "NHB_SD_PFY", "TRUCK_PFY", "HBO_LD_PFY", "HBSHOP_LD_PFY", "HBW_LD_PFY", "NHB_LD_PFY", "HBO_EF_PFY", "NHB_EF_PFY", "TRUCK_EF_PFY"}
        Opts.Field.[Attr Fields] = {"HBO_SD_AFY", "HBSHOP_SD_AFY", "HBW_SD_AFY", "NHB_SD_AFY", "TRUCK_AFY","HBO_LD_AFY", "HBSHOP_LD_AFY", "HBW_LD_AFY", "NHB_LD_AFY", "HBO_EF_AFY", "NHB_EF_AFY", "TRUCK_EF_AFY"}
        if period > 11 then do
			Opts.Field.[FF Table Times] = { , , , , , "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t", "LDFrictionFactors2022.t"}
			end
		else do
			Opts.Field.[FF Table Times] = { , , , , , "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t", "LDFrictionFactors2009.t"}
			end
        Opts.Field.[FF Table Fields] = { , , , , , "[HBO_LD]", "[HBSHOP_LD]", "[HBW_LD]", "[NHB_LD]", "[HBO_EF]", "[NHB_EF]", "[TRUCK_EF]"}
        Opts.Output.[Output Matrix].Label = "Gravity Matrix"
        Opts.Output.[Output Matrix].[File Name] = fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx"
		ret_value_gravfy = RunMacro("TCB Run Procedure", "Gravity", Opts, &Ret)
		
        //Close everything and void Options
        maps = GetMapNames()
        for i = 1 to maps.length do
            CloseMap(maps[i])
            end

        vws = GetViewNames()
        for i = 1 to vws.length do
            CloseView(vws[i])
            end
            
        Opts = null

		end

endMacro