/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 5. 윈도우 함수를 활용한 영업부서 및 제품별 판매 실적 분석
===============================================================================

[과제 개요 및 실무 시나리오]
개별 거래를 유지하면서 부서 평균과 전체 판매금액 및 거래 비중을 분석합니다.

[과제 목표]
윈도우 함수, CASE WHEN 및 비즈니스 지표 해석

[사용 환경]
- PostgreSQL, DBeaver

[데이터베이스 준비 안내]
Part 0 SQL을 실행하여 관계형 테이블을 준비하세요.
분석 기간: 2025-04-01 이상, 2025-07-01 미만
반품을 제외한 모든 판매 거래를 분석합니다. 결제 상태는 제한하지 않습니다.
할인 등이 반영된 sale_amount를 사용하며 기존 테이블을 수정하거나 삭제하지 않습니다.

[사용 데이터]
- 원본 파일: 제약회사_제품판매_데이터.csv
- 테이블: sales, products, product_groups, customers, sales_departments

[제출 결과물]
- 문제별 SQL 코드, 실행 결과 또는 화면 캡처
- 검증 결과 및 판단 근거, 필수 설명(주석)
- 기존 Part 1~3과 동일한 GitHub 저장소에 제출

[실행 전 확인]
Part 4를 먼저 완료하고 base_sales View가 존재하는지 확인하세요.
===============================================================================
*/
SET search_path TO public;
SELECT * FROM base_sales;
/* ============================================================================
문제 5-1. 윈도우 함수를 활용한 영업부서 및 제품별 판매 실적 분석
===============================================================================
[필수 요구사항]
1. Part 4에서 생성한 base_sales View를 사용하세요.
2. AVG(), SUM() 윈도우 함수로 다음 값을 계산하세요.
   dept_avg_sales: 부서 평균 거래 판매금액
   dept_total_sales: 부서 전체 판매금액
   sales_diff = sale_amount - dept_avg_sales
   sales_ratio = (sale_amount / dept_total_sales) * 100
3. CASE WHEN으로 sales_level을 생성하세요.
   평균 초과: 개별 금액 > 부서 평균
   평균 동일: 개별 금액 = 부서 평균
   평균 미만: 개별 금액 < 부서 평균
4. 다음 10개 컬럼을 출력하세요.
   sale_id, sale_date, sales_dept_name, product_name, sale_amount,
   dept_avg_sales, dept_total_sales, sales_diff, sales_ratio, sales_level
5. 평균, 차이, 비중은 소수점 둘째 자리까지 표시하세요.
   평균 초과 여부는 반올림 전 값으로 판단하세요.
6. sales_dept_id 오름차순, sale_amount 내림차순, sale_id 오름차순으로 정렬하세요.
7. 결과 행 수가 base_sales 행 수와 동일한지 확인하세요.

[유의사항]
정수 나눗셈 및 분모가 0인 경우를 고려하세요.
===============================================================================
*/

-- 5-1. 개별 거래의 영업부서 평균 대비 판매 실적 분석 SQL 작성
SELECT
	sale_id,
	sale_date,
	sales_dept_name,
	product_name,
	sale_amount,
	ROUND(dept_avg_sales, 2) AS dept_avg_sales,
	dept_total_sales,
	ROUND(sale_amount - dept_avg_sales, 2) AS sales_diff,
	ROUND(
		sale_amount::NUMERIC
		/ NULLIF(dept_total_sales, 0) * 100,
		2
	) AS sales_ratio,

	CASE
		WHEN sale_amount > dept_avg_sales
			THEN '평균 초과'
		WHEN sale_amount = dept_avg_sales
			THEN '평균 동일'
		WHEN sale_amount < dept_avg_sales
			THEN '평균 미만'
		ELSE '판단 오류'
	END AS sales_level

FROM (
	SELECT
		*,
		AVG(sale_amount) OVER (
			PARTITION BY sales_dept_id
		)AS dept_avg_sales,
		SUM(sale_amount) OVER(
			PARTITION BY sales_dept_id
		)AS dept_total_sales
	FROM base_sales
) AS dept_stats

ORDER BY
	sales_dept_id ASC,
	sale_amount DESC,
	sale_id ASC;


-- 분석 결과와 base_sales의 행 수 비교 SQL 작성
SELECT
	(SELECT COUNT(*) FROM base_sales) AS before_count,
	COUNT(*) AS after_count
FROM (
	SELECT
		sale_id,
		sale_date,
		sales_dept_name,
		product_name,
		sale_amount,
		ROUND(dept_avg_sales, 2) AS dept_avg_sales,
		dept_total_sales,
		ROUND(sale_amount - dept_avg_sales, 2) AS sales_diff,
		ROUND(
			sale_amount::NUMERIC
			/ NULLIF(dept_total_sales, 0) * 100,
			2
		) AS sales_ratio,
	
		CASE
			WHEN sale_amount > dept_avg_sales
				THEN '평균 초과'
			WHEN sale_amount = dept_avg_sales
				THEN '평균 동일'
			WHEN sale_amount < dept_avg_sales
				THEN '평균 미만'
			ELSE '판단 오류'
		END AS sales_level	

	FROM (
		SELECT
			*,
			AVG(sale_amount) OVER (
				PARTITION BY sales_dept_id
			)AS dept_avg_sales,
			SUM(sale_amount) OVER(
				PARTITION BY sales_dept_id
			)AS dept_total_sales
		FROM base_sales
	) AS dept_stats
) AS d

-- 해석에 필요한 추가 확인 SQL 작성 (필요한 경우)

-- 질문 3번 참고용 쿼리
/* -- 영업 부서별 판매 실적 집계 -- */
SELECT
	s.sales_dept_id,
	s_d.sales_dept_name,
    s_d.sales_region,
    COUNT(*) AS transaction_count,
    SUM(s.quantity) AS total_quantity,
    SUM(s.sale_amount) AS total_sales_amount,
    ROUND(AVG(s.sale_amount), 2) AS avg_sales_amount
FROM sales AS s
JOIN sales_departments AS s_d
	ON s.sales_dept_id = s_d.sales_dept_id
WHERE
	s.sale_date >= '2025-04-01'
	AND s.sale_date < '2025-07-01'
	AND s.sales_type <> '반품'
GROUP BY s.sales_dept_id, s_d.sales_dept_name, s_d.sales_region
ORDER BY total_sales_amount DESC;

/* ============================================================================
[필수 설명 및 결과 해석]
1. 평균 거래 판매금액이 가장 높은 부서와 낮은 부서 및 각각의 평균을 제시하세요.
답변: 평균 거래 판매금액이 가장 높은 부서는 충청영업팀(평균판매금액 1,560,650.13원)이고,
	가장 낮은 부서는 강원영업팀(평균판매금액 618,447.81원)이다.

2. 한 부서를 선택하여 판매 비중이 가장 높은 거래의 비중과 의미를 설명하세요.
답변: 강원영업팀에서 판매 비중이 가장 높았던 리피다운정 20mg 거래의 비중은 19.08으로 전체
	판매량의 19.08%를 차지했다. 

3. 평균 거래 판매금액 1위 부서가 전체 판매금액도 1위인지 거래 건수와 관련지어 설명하세요.
답변: 평균 거래 판매금액 1위 부서는 충청영업팀이고, 전체 판매금액 1위 부서는 호남영업팀이다.
	충청영업팀의 거래 건수는 15 개 인 데 반해 호남영업팀의 거래 건수는 26 개로 7 개 팀
	가운데 가장 높은 수치다. 호남영업팀의 평균 거래 판매금액은 1,326,575.65원으로 충청영업
	팀보다 낮은 금액이였지만 많은 거래 건수를 기록하였기 때문에 전체 판매금액 1위를 달성한
	것으로 보인다.

4. 평균 및 전체 판매금액만으로 업무 성과를 평가할 때의 한계를 설명하세요.
답변: 평균 판매금액만 보았을 때는 전반적인 판매 실적을 판단하기 힘들었고, 전체 판매금액만
	보았을 때는 거래처와 거래를 얼만큼 성사 시키고 있는지 개략적인 판단이 어려웠다.

===============================================================================
*/

/*
[제출 전 확인]
[ ] AVG와 SUM을 윈도우 함수로 사용했다.
[ ] PARTITION BY 기준은 영업부서 ID이다.
[ ] 개별 거래 행을 유지하고 결과 행 수를 검증했다.
[ ] 판매 비중의 분모는 부서 전체 판매금액이다.
[ ] 차이, 분류, 반올림 및 정렬 조건을 충족했다.
[ ] 실제 수치로 지표와 성과 평가의 한계를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
