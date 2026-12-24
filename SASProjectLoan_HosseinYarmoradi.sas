PROC IMPORT OUT= Loan 
            DATAFILE= "H:\College\SAS_Project_Course\Pro_Fin_Course_H\loan_data.csv" 
            DBMS=CSV REPLACE;
     GETNAMES=YES;
     DATAROW=2; 
RUN;


* Display records: Show the first 5 and last 5 records of the dataset.;

proc print data=Loan(obs=5);
run;
PROC PRINT DATA=Loan(firstobs=3316 obs=3320);
RUN;


* Identify data types: Check and note the data types for each variable.;

proc contents data=Loan;
run;


* Missing entries: Determine the number of missing entries per variable.;

proc means data=Loan  n nmiss ;
run;
PROC FREQ DATA=Loan;
    TABLES gender education loan_intent / MISSING;
RUN;


* Duplicate records: Identify and count any duplicate records.;

PROC SORT DATA=Loan OUT=sorted_data NODUPKEY DUPOUT=duplicates;  
    BY _ALL_;  
RUN;  

proc sql; 
    create table cnt_duplicate as
    select count(*) as Count
    from (
        select ID_person
        from Loan
        group by ID_person
        having count(*) > 1
    );
quit;
data result_unique;
    set cnt_duplicate;    
    if Count = 0 then 
        message = "Datas does not have duplicate.";
    else 
        message = "Datas has duplicate.";
run;

proc print data=result_unique noobs;
    var message;
run;

* Univariate analysis;

proc univariate data=Loan (drop=loan_status);
var _numeric_;
histogram / normal
kernel;
run;

proc freq data=Loan;
    tables loan_status gender education loan_intent / plots=freqplot;
run;


* Outlier;

proc sgplot data=Loan;
    vbox age;
run;
proc sgplot data=Loan;
    vbox income ;
run;
proc sgplot data=Loan;
    vbox loan_amnt;
run;
proc sgplot data=Loan;
    vbox loan_rate ;
run;
proc sgplot data=Loan;
    vbox credit_score;
run;


* Bivariate analysis ;

PROC FREQ DATA=Loan;
    TABLES gender * loan_status / CHISQ;
RUN;

PROC SGPLOT DATA=Loan;
    VBAR gender / GROUP=loan_status GROUPDISPLAY=CLUSTER;
RUN;

PROC CORR DATA=Loan;
    VAR income credit_score;
RUN;

PROC SGPLOT DATA=Loan;
    SCATTER X=credit_score Y=income;
RUN;

proc univariate data=Loan normal;
class loan_status;
var credit_score;
run;

PROC NPAR1WAY DATA=Loan WILCOXON;
    CLASS loan_status;  
    VAR credit_score;   
RUN;


* Split the dataset into training and testing subsets;

proc surveyselect data=Loan rate=0.70 outall out=result seed=12345; 
run;
data traindata testdata;
set result;
if selected=1 then output traindata;
else output testdata;
run;

proc freq data=result;
table Selected;
run;


* Model;

proc logistic data=traindata plots=(ROC); 
class gender(param=ref)     
      education (param=ref)
      loan_intent (param=ref) ;
model loan_status(event="1")= age gender education income loan_amnt loan_intent	
                              loan_rate	credit_score / details lackfit; 
score data=testdata out=testpred outroc=vroc;
roc; 
roccontrast;
output out=predicted_data p=prob_predicted xbeta=linpred;
run; 
quit;


*Confusion matrix;

proc sort data=testpred;
by descending F_loan_status descending I_loan_status;
run;
PROC FREQ DATA=testpred order=data;
    TABLES F_loan_status*I_loan_status / out=CellCounts;
RUN;
      data CellCounts;
        set CellCounts;
        Match=0;
        if F_loan_status=I_loan_status then Match=1;
        run;
      proc means data=CellCounts mean;
        freq count;
        var Match;
        run;
quit;


* Accuracy , Recall;

proc freq data=testpred;
   tables F_loan_status * I_loan_status / out=ConfMatrix;
run;

data Metrics;
   set ConfMatrix;
   if F_loan_status = 1 and I_loan_status = 1 then TP = count;
   if F_loan_status = 0 and I_loan_status = 1 then FP = count;
   if F_loan_status = 1 and I_loan_status = 0 then FN = count;
   if F_loan_status = 0 and I_loan_status = 0 then TN = count;
run;

proc means data=Metrics sum;
   var TP FP FN TN;
   output out=Results sum=TP FP FN TN;
run;

data FinalMetrics;
   set Results;
   Precision_Approved = TP / (TP + FP);  /* Positive Predictive Value */
   Recall_Approved = TP / (TP + FN);     /* Sensitivity */
   Accuracy = (TP + TN) / (TP + TN + FP + FN);  /* Overall model accuracy */
   Specificity = TN / (TN + FP);  /* True Negative Rate */
run;

proc print data=FinalMetrics;
run;



















