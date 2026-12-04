Macro "Forecast" (out_path, vtm_map, period, growth_table, pass_growth, truck_growth)

	RunMacro("TCB Init")

	//Create a sub-folder in the output directory for the forecast output files
	by = 2010
	fy = by + period

	om9 = OpenMap(vtm_map, { })
	
	if period = 5 then do 

		fy_outpath = out_path + "\\" + "Update_Year_2015"
		CreateDirectory(fy_outpath)

		//Get necessary info on TAZ layer
		taz_layer_info = GetLayerInfo("Vermont TAZs")
			
		//Clear fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"HHsFY","RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","VT_TripsFY","VT_Truck_TripsFY","HBO_EF_AttractFY","NHB_EF_AttractFY"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Open the table of growth rates
		per5_growth_table_spec = SplitPath(growth_table)
		per5_growth_table = per5_growth_table_spec[1] + per5_growth_table_spec[2] + "2010-2015 Growth Rates.bin"
		per5_grates_view = OpenTable("2010-2015 Growth Rates", "FFB", {per5_growth_table})
		
		//Read the columns into arrays
		county_vec = GetDataVector(per5_grates_view + "|", "County", {{"Missing as Zero", "False"}})
		retail_vec  = GetDataVector(per5_grates_view + "|", "Retail", {{"Missing as Zero", "False"}})
		manuf_vec  = GetDataVector(per5_grates_view + "|", "Manufacturing", {{"Missing as Zero", "False"}})
		nonmanuf_vec  = GetDataVector(per5_grates_view + "|", "Non-Manufacturing", {{"Missing as Zero", "False"}})
		gov_vec  = GetDataVector(per5_grates_view + "|", "Government", {{"Missing as Zero", "False"}})
		educ_vec  = GetDataVector(per5_grates_view + "|", "Education", {{"Missing as Zero", "False"}})
		pop_vec  = GetDataVector(per5_grates_view + "|", "Population", {{"Missing as Zero", "False"}})
		ef_att_vec = (retail_vec + nonmanuf_vec)/2
		
		county_arr = VectorToArray(county_vec)
		retail_arr = VectorToArray(retail_vec)
		manuf_arr = VectorToArray(manuf_vec)
		nonmanuf_arr = VectorToArray(nonmanuf_vec)
		gov_arr = VectorToArray(gov_vec)
		educ_arr = VectorToArray(educ_vec)
		pop_arr = VectorToArray(pop_vec)
		ef_att_arr = VectorToArray(ef_att_vec)
		
		//This loop creates an array of growth factors for each county by growth category and calculates the forecasted population and employment totals for the forecast year
		
		for k = 1 to county_arr.length do

			retail_gfactor = pow(1 + retail_arr[k], period)
			manuf_gfactor = pow(1 + manuf_arr[k], period)
			nonmanuf_gfactor = pow(1 + nonmanuf_arr[k], period)
			gov_gfactor = pow(1 + gov_arr[k], period)
			educ_gfactor = pow(1 + educ_arr[k], period)
			pop_gfactor = pow(1 + pop_arr[k], period)
			
			//Grow external-far attraction K_score by the average of retail and non-manufacturing growth rates
			ef_attracts = pow(1 + ef_att_arr[k], period)
			
			//Apply the growth rates to get forecast totals and fill them into the TAZ layer
			Opts = null
			Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "By County", "Select * where [County Code] = " + I2S(county_arr[k])}
			Opts.Global.Fields = {"RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","HHsFY","HBO_EF_AttractFY", "NHB_EF_AttractFY"}
			Opts.Global.Method = "Formula"
			Opts.Global.Parameter = {"RET2009 * " + R2S(retail_gfactor), "MAN2009 * " + R2S(manuf_gfactor),"N_MAN2009 * " + R2S(nonmanuf_gfactor), "GOV2009 * " + R2S(gov_gfactor), "EDUC2009 * " + R2S(educ_gfactor), "HHs_2010_Census * " + R2S(pop_gfactor),"HBO_EF_Attract * " + R2S(ef_attracts), "NHB_EF_Attract * " + R2S(ef_attracts)}
			ret_value_filldat6 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)

			end

		end

	else if period > 8 then do

		if period = 9 then do
			fy_outpath = out_path + "\\" + "Update_Year_2019"
			end
		else do
			fy_str = R2S(fy)
			fy_outpath = out_path + "\\" + "Forecast_Year_" + fy_str
			end

		CreateDirectory(fy_outpath)

		//For the 2019 "forecast", growth will occur from 2015 on, not from 2010 on
		new_period = period - 5

		//Get necessary info on TAZ layer
		taz_layer_info = GetLayerInfo("Vermont TAZs")
			
		//Clear fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"HHsFY","RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","VT_TripsFY","VT_Truck_TripsFY","HBO_EF_AttractFY","NHB_EF_AttractFY"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Open the table of growth rates
		grates_view = OpenTable("Growth Rates", "FFB", {growth_table})
		
		//Read the columns into arrays
		county_vec = GetDataVector(grates_view + "|", "County", {{"Missing as Zero", "False"}})
		retail_vec  = GetDataVector(grates_view + "|", "Retail", {{"Missing as Zero", "False"}})
		manuf_vec  = GetDataVector(grates_view + "|", "Manufacturing", {{"Missing as Zero", "False"}})
		nonmanuf_vec  = GetDataVector(grates_view + "|", "Non-Manufacturing", {{"Missing as Zero", "False"}})
		gov_vec  = GetDataVector(grates_view + "|", "Government", {{"Missing as Zero", "False"}})
		educ_vec  = GetDataVector(grates_view + "|", "Education", {{"Missing as Zero", "False"}})
		pop_vec  = GetDataVector(grates_view + "|", "Population", {{"Missing as Zero", "False"}})
		ef_att_vec = (retail_vec + nonmanuf_vec)/2
		
		county_arr = VectorToArray(county_vec)
		retail_arr = VectorToArray(retail_vec)
		manuf_arr = VectorToArray(manuf_vec)
		nonmanuf_arr = VectorToArray(nonmanuf_vec)
		gov_arr = VectorToArray(gov_vec)
		educ_arr = VectorToArray(educ_vec)
		pop_arr = VectorToArray(pop_vec)
		ef_att_arr = VectorToArray(ef_att_vec)
		
		//This loop creates an array of growth factors for each county by growth category and calculates the forecasted population and employment totals for the forecast year

		
		//Get data vectors from the 2015 balanced_trip_table to apply new growth factors
		per5_output_table = OpenTable("Previous Trip Table", "FFB", {out_path + "\\" + "Update_Year_2015" + "\\2015balanced_trip_table.bin"}, )
		per5_output_vecs = GetDataVectors(per5_output_table + "|", {"[TAZ ID]", "[County Code]", "RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","HHsFY","HBO_EF_AttractFY", "NHB_EF_AttractFY"}, {{"Column Based", "True"}})
		
		for k = 1 to county_arr.length do

			curr_set = SelectByQuery("ByCounty", "Several", "Select * where [County Code] = " + I2S(county_arr[k]), )

			if curr_set > 0 then do
			
				retail_gfactor = pow(1 + retail_arr[k], new_period)
				manuf_gfactor = pow(1 + manuf_arr[k], new_period)
				nonmanuf_gfactor = pow(1 + nonmanuf_arr[k], new_period)
				gov_gfactor = pow(1 + gov_arr[k], new_period)
				educ_gfactor = pow(1 + educ_arr[k], new_period)
				pop_gfactor = pow(1 + pop_arr[k], new_period)
				ef_attracts = pow(1 + ef_att_arr[k], new_period)

				dim ret_sub_arr[curr_set]
				dim man_sub_arr[curr_set]
				dim nman_sub_arr[curr_set]
				dim gov_sub_arr[curr_set]
				dim educ_sub_arr[curr_set]
				dim hhs_sub_arr[curr_set]
				dim hboef_sub_arr[curr_set]
				dim nhbef_sub_arr[curr_set]

				i = 1

				for s = 1 to per5_output_vecs[1].length do
					if per5_output_vecs[2][s] = county_arr[k] then do
						ret_sub_arr[i] = per5_output_vecs[3][s]*retail_gfactor
						man_sub_arr[i] = per5_output_vecs[4][s]*manuf_gfactor
						nman_sub_arr[i] = per5_output_vecs[5][s]*nonmanuf_gfactor
						gov_sub_arr[i] = per5_output_vecs[6][s]*gov_gfactor
						educ_sub_arr[i] = per5_output_vecs[7][s]*educ_gfactor
						hhs_sub_arr[i] = per5_output_vecs[8][s]*pop_gfactor
						hboef_sub_arr[i] = per5_output_vecs[9][s]*ef_attracts
						nhbef_sub_arr[i] = per5_output_vecs[10][s]*ef_attracts
						i = i + 1
						end
					end

				ret_sub_vec = ArrayToVector(ret_sub_arr)
				man_sub_vec = ArrayToVector(man_sub_arr)
				nman_sub_vec = ArrayToVector(nman_sub_arr)
				gov_sub_vec = ArrayToVector(gov_sub_arr)
				educ_sub_vec = ArrayToVector(educ_sub_arr)
				hhs_sub_vec = ArrayToVector(hhs_sub_arr)
				hboef_sub_vec = ArrayToVector(hboef_sub_arr)
				nhbef_sub_vec = ArrayToVector(nhbef_sub_arr)

				SetDataVectors(taz_layer_info[11] + "|ByCounty", {{"[RETFY]", ret_sub_vec}, {"[MANFY]", man_sub_vec}, {"[N_MANFY]", nman_sub_vec}, {"[GOVFY]", gov_sub_vec}, {"[EDUCFY]", educ_sub_vec}, {"[HHsFY]", hhs_sub_vec}, {"[HBO_EF_AttractFY]", hboef_sub_vec}, {"[NHB_EF_AttractFY]", nhbef_sub_vec}}, )

				end

			end

		end

    //External-far growth modeling equation: VT_Trips = No. of Pass Vehicles * 0.009163 + 4957 - 46.6 * Dist2VT
    //External-far forecast equation: VT_TripsFY = VT_Trips * pow(1 + pass_growth, period) + 4957 - 46.6 * Dist2VT
    //Parameters:
    t = 0.009163
    u = 4957
    v = -46.6
    
    //Growth factors for external-far passenger cars and trucks
    pass_rate = pow(1 + pass_growth, period)
    truck_rate = pow(1 + truck_growth, period)
    
    //Fill forecasted trips to/from Vermont for passenger cars and trucks into the appropriate columns of the TAZ table
    vw_set = RunMacro("TCB Create View Set", taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "External Far", "Select * where [Dist2VT] > 30")
    {vw, set} = SplitString(vw_set)
    expr_fld1 = CreateExpression(taz_layer_info[11], "Forecast VT Trips", "if (VT_Trips * " + R2S(pass_rate) + "+" + R2S(u) + " + " + R2S(v) + " * Dist2VT) > 0 then VT_Trips * " + R2S(pass_rate) + "+" + R2S(u) + " + " + R2S(v) + " * Dist2VT else 0", {{"Type", "Real"}, {"Width", 12}})
    vec1 = GetDataVector(vw_set, expr_fld1,)
    SetDataVector(vw_set, "VT_TripsFY", vec1,)
    DestroyExpression(GetFieldFullSpec(vw, expr_fld1))
    
    expr_fld2 = CreateExpression(taz_layer_info[11], "Forecast Truck", "VT_Truck_Trips * " + R2S(truck_rate), {{"Type", "Real"}, {"Width", 12}})
    vec2 = GetDataVector(vw_set, expr_fld2,)
    SetDataVector(vw_set, "VT_Truck_TripsFY", vec2,)
    DestroyExpression(GetFieldFullSpec(vw, expr_fld2))
	
	//Close everything and void Opts
	maps = GetMapNames()
	for i = 1 to maps.length do
		CloseMap(maps[i])
		end

	vws = GetViewNames()
	for i = 1 to vws.length do
		CloseView(vws[i])
		end
		
	Opts = null
	
endMacro